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
                VALUES (1, :mesa_id, 1)
                RETURNING id, numero
            ");
            $stmt->execute(['mesa_id' => $mesa_id]);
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

        // Pega o JSON enviado pelo JavaScript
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
            $db->beginTransaction(); // Inicia a transação (se um item falhar, cancela tudo)

            // Precisamos buscar o preco e nome originais do banco (Snapshot)
            $stmtProduto = $db->prepare("SELECT nome, preco FROM produtos WHERE id = :id");

            // Prepara o insert do item
            $stmtInsert = $db->prepare("
                INSERT INTO comanda_itens 
                (comanda_id, produto_id, nome_snapshot, quantidade, preco_unitario, criado_por) 
                VALUES (:comanda_id, :produto_id, :nome, :qtd, :preco, 1)
            ");

            foreach ($itens as $item) {
                // Busca o produto no banco para garantir o preço e nome corretos
                $stmtProduto->execute(['id' => $item['id']]);
                $produtoDb = $stmtProduto->fetch();

                if (!$produtoDb) {
                    throw new \Exception("Produto ID {$item['id']} não encontrado.");
                }

                // Insere o item na comanda
                $stmtInsert->execute([
                    'comanda_id' => $comanda_id,
                    'produto_id' => $item['id'],
                    'nome' => $produtoDb['nome'],
                    'qtd' => $item['quantidade'],
                    'preco' => $produtoDb['preco']
                ]);
            }

            $db->commit(); // Confirma tudo no banco

            echo json_encode(['success' => true, 'mensagem' => 'Pedido enviado com sucesso!']);

        } catch (\Exception $e) {
            $db->rollBack(); // Desfaz se der erro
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
                VALUES (:comanda_id, :forma, :valor, :recebido, 1)
            ");

            $stmt->execute([
                'comanda_id' => $dados['comanda_id'],
                'forma' => $dados['forma_pagamento'],
                'valor' => $dados['valor'],
                'recebido' => $dados['valor_recebido']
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
}