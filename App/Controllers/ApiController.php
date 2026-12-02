<?php
namespace App\Controllers;

use Core\Database;
use PDOException;

class ApiController
{
    public function abrirComanda($mesa_id)
    {
        // Avisa o navegador que a resposta será um JSON
        header('Content-Type: application/json; charset=utf-8');

        // Garante que só aceitamos requisições POST
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            http_response_code(405);
            echo json_encode(['success' => false, 'erro' => 'Método não permitido. Use POST.']);
            return;
        }

        try {
            $db = Database::getInstance();

            // Insere a comanda. 
            // O banco vai gerar o 'numero' automaticamente (trigger) 
            // e vai mudar o status da mesa para 'ocupada' (outro trigger).
            $stmt = $db->prepare("
                INSERT INTO comandas (estabelecimento_id, mesa_id, usuario_abertura_id) 
                VALUES (1, :mesa_id, :usuario_id)
                RETURNING id, numero
            ");
            $stmt->execute([
                'mesa_id' => $mesa_id,
                'usuario_id' => $_SESSION['usuario_id'] // <-- AQUI
            ]);

            $comanda = $stmt->fetch();

            echo json_encode([
                'success' => true,
                'mensagem' => 'Comanda aberta com sucesso!',
                'comanda_id' => $comanda['id'],
                'numero' => $comanda['numero']
            ]);

        } catch (PDOException $e) {
            http_response_code(400);
            // Se a mesa já tiver comanda aberta, o índice único do banco vai bloquear e cair aqui
            echo json_encode(['success' => false, 'erro' => 'Erro no banco de dados: ' . $e->getMessage()]);
        } catch (\Exception $e) {
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => 'Erro interno: ' . $e->getMessage()]);
        }
    }

    public function lancarItens()
    {
        header('Content-Type: application/json; charset=utf-8');
        $json = file_get_contents('php://input');
        $dados = json_decode($json, true);

        if (!$dados || empty($dados['itens'])) {
            http_response_code(400);
            echo json_encode(['success' => false, 'erro' => 'Nenhum item recebido.']);
            return;
        }

        $comanda_id = $dados['comanda_id'];
        $itens = $dados['itens'];

        try {
            $db = Database::getInstance();
            $db->beginTransaction();

            // Agrupa por produto_id E produto_variacao_id
            $stmtExist = $db->prepare("
                SELECT produto_id, produto_variacao_id, SUM(quantidade) as qtd_total 
                FROM comanda_itens 
                WHERE comanda_id = :comanda_id AND status != 'cancelado'
                GROUP BY produto_id, produto_variacao_id
            ");
            $stmtExist->execute(['comanda_id' => $comanda_id]);

            // Monta um array associativo com chave composta: "ID_PRODUTO_ID_VARIACAO"
            $itensNoBanco = [];
            while ($row = $stmtExist->fetch(\PDO::FETCH_ASSOC)) {
                $varId = $row['produto_variacao_id'] ?? 'null';
                $chave = $row['produto_id'] . '_' . $varId;
                $itensNoBanco[$chave] = (float) $row['qtd_total'];
            }

            $stmtInsert = $db->prepare("
                INSERT INTO comanda_itens 
                (comanda_id, produto_id, produto_variacao_id, nome_snapshot, quantidade, preco_unitario, criado_por) 
                VALUES (:comanda_id, :produto_id, :variacao_id, :nome, :qtd, :preco, :criado_por)
            ");


            foreach ($itens as $item) {
                $qtdNoCarrinho = (float) $item['quantidade'];
                $variacaoId = isset($item['variacao_id']) && $item['variacao_id'] !== null ? (int) $item['variacao_id'] : null;

                $varKey = $variacaoId ?? 'null';
                $chave = $item['id'] . '_' . $varKey;
                $qtdNoBanco = $itensNoBanco[$chave] ?? 0;

                // A DIFERENÇA é o que realmente precisa ser inserido
                $qtdParaInserir = $qtdNoCarrinho - $qtdNoBanco;

                if ($qtdParaInserir > 0) {
                    // Busca o preço correto (na variação ou no produto base)
                    if ($variacaoId) {
                        $stmtPreco = $db->prepare("SELECT preco FROM produto_variacoes WHERE id = :id");
                        $stmtPreco->execute(['id' => $variacaoId]);
                        $precoDb = $stmtPreco->fetch()['preco'];
                    } else {
                        $stmtPreco = $db->prepare("SELECT preco FROM produtos WHERE id = :id");
                        $stmtPreco->execute(['id' => $item['id']]);
                        $precoDb = $stmtPreco->fetch()['preco'];
                    }

                    $stmtInsert->execute([
                        'comanda_id' => $comanda_id,
                        'produto_id' => $item['id'],
                        'variacao_id' => $variacaoId,
                        'nome' => $item['nome'],
                        'qtd' => $qtdParaInserir,
                        'preco' => $precoDb,
                        'criado_por' => $_SESSION['usuario_id'] // <-- A chave que estava faltando
                    ]);
                }
            }

            $db->commit();
            echo json_encode(['success' => true, 'mensagem' => 'Pedido enviado!']);

        } catch (\Exception $e) {
            $db->rollBack();
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
        }
    }

    public function registrarPagamento()
    {
        header('Content-Type: application/json; charset=utf-8');
        $json = file_get_contents('php://input');
        $dados = json_decode($json, true);

        if ($dados['valor'] <= 0) {
            http_response_code(400);
            echo json_encode(['success' => false, 'erro' => 'O valor do pagamento deve ser maior que zero.']);
            return;
        }

        if (!$dados || empty($dados['comanda_id'])) {
            http_response_code(400);
            echo json_encode(['success' => false, 'erro' => 'Dados inválidos.']);
            return;
        }

        try {
            $db = Database::getInstance();

            // O trigger do banco vai fechar a comanda e liberar a mesa automaticamente!
            $stmt = $db->prepare("
                INSERT INTO pagamentos 
                (comanda_id, forma_pagamento, valor, valor_recebido, registrado_por) 
                VALUES (:comanda_id, :forma, :valor, :recebido, :registrado_por)
            ");

            $stmt->execute([
                'comanda_id' => $dados['comanda_id'],
                'forma' => $dados['forma_pagamento'],
                'valor' => $dados['valor'],
                'recebido' => $dados['valor_recebido'],
                'registrado_por' => $_SESSION['usuario_id']
            ]);

            echo json_encode(['success' => true]);

        } catch (\Exception $e) {
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
        }
    }

    public function cancelarComanda($comanda_id)
    {
        header('Content-Type: application/json; charset=utf-8');

        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            http_response_code(405);
            echo json_encode(['success' => false, 'erro' => 'Método não permitido.']);
            return;
        }

        try {
            $db = Database::getInstance();

            // Atualiza o status da comanda para cancelada
            $stmt = $db->prepare("UPDATE comandas SET status = 'cancelada', fechada_em = now() WHERE id = :id AND status = 'aberta'");
            $stmt->execute(['id' => $comanda_id]);

            if ($stmt->rowCount() > 0) {
                // Registra na auditoria
                $stmtEvento = $db->prepare("
                    INSERT INTO eventos_comanda (comanda_id, usuario_id, tipo_evento, detalhes) 
                    VALUES (:comanda_id, 1, 'cancelamento_comanda', '{\"motivo\": \"Desistência do cliente\"}')
                ");
                $stmtEvento->execute(['comanda_id' => $comanda_id]);

                echo json_encode(['success' => true]);
            } else {
                echo json_encode(['success' => false, 'erro' => 'Comanda não encontrada ou já está fechada.']);
            }

        } catch (\Exception $e) {
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
        }
    }

    public function esgotarProduto($produto_id)
    {
        header('Content-Type: application/json; charset=utf-8');
        try {
            $db = Database::getInstance();
            // Define o produto como indisponível
            $stmt = $db->prepare("UPDATE produtos SET disponivel = false WHERE id = :id");
            $stmt->execute(['id' => $produto_id]);

            echo json_encode(['success' => true]);
        } catch (\Exception $e) {
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
        }
    }

    public function alternarReserva($mesa_id)
    {
        header('Content-Type: application/json; charset=utf-8');

        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            http_response_code(405);
            echo json_encode(['success' => false, 'erro' => 'Método não permitido.']);
            return;
        }

        try {
            $db = Database::getInstance();

            // Se a mesa estiver 'livre', vira 'reservada'. Se estiver 'reservada', volta para 'livre'.
            // Se estiver ocupada, não faz nada (proteção).
            $stmt = $db->prepare("
                UPDATE mesas 
                SET status = CASE 
                    WHEN status = 'livre' THEN 'reservada' 
                    WHEN status = 'reservada' THEN 'livre' 
                    ELSE status 
                END 
                WHERE id = :id
            ");
            $stmt->execute(['id' => $mesa_id]);

            echo json_encode(['success' => true]);

        } catch (\Exception $e) {
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
        }
    }

    public function mudarStatusItem()
    {
        header('Content-Type: application/json; charset=utf-8');
        $json = file_get_contents('php://input');
        $dados = json_decode($json, true);

        if (!$dados || !isset($dados['item_id']) || !isset($dados['novo_status'])) {
            http_response_code(400);
            echo json_encode(['success' => false, 'erro' => 'Dados inválidos.']);
            return;
        }

        try {
            $db = Database::getInstance();

            // Define os campos de data de acordo com o status
            $campoData = '';
            if ($dados['novo_status'] === 'em_preparo')
                $campoData = ", iniciado_em = now()";
            if ($dados['novo_status'] === 'pronto')
                $campoData = ", pronto_em = now()";
            if ($dados['novo_status'] === 'entregue')
                $campoData = ", entregue_em = now()";

            $stmt = $db->prepare("
                UPDATE comanda_itens 
                SET status = :status {$campoData} 
                WHERE id = :id
            ");

            $stmt->execute([
                'status' => $dados['novo_status'],
                'id' => $dados['item_id']
            ]);

            echo json_encode(['success' => true]);

        } catch (\Exception $e) {
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
        }
    }
}