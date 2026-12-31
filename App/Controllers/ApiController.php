<?php

namespace App\Controllers;

use Core\Database;
use PDOException;

class ApiController
{
    public function abrirComanda($mesa_id)
    {
        header('Content-Type: application/json; charset=utf-8');

        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            http_response_code(405);
            echo json_encode(['success' => false, 'erro' => 'Método não permitido. Use POST.']);
            return;
        }

        try {
            $db = Database::getInstance();

            // 1. Verifica se o caixa está aberto
            $caixaModel = new \App\Models\Caixa();
            $sessao = $caixaModel->getSessaoAberta();

            if (!$sessao) {
                echo json_encode(['success' => false, 'erro' => 'O caixa está FECHADO. Peça ao gerente para abrir o caixa.']);
                return;
            }

            // 2. Pega o cover e a taxa DIRETAMENTE da sessão do caixa aberto
            $valor_cover = (float) $sessao['valor_cover'];
            // Garantimos que false vire 'false' (string) para o PostgreSQL
            $aplicar_taxa = ($sessao['aplicar_taxa'] === true || $sessao['aplicar_taxa'] === 't' || $sessao['aplicar_taxa'] === 'true') ? 'true' : 'false';

            // 3. Insere a comanda
            $stmt = $db->prepare("
                INSERT INTO comandas (estabelecimento_id, mesa_id, usuario_abertura_id, couvert_artistico, aplicar_taxa) 
                VALUES (1, :mesa_id, :usuario_id, :cover, :taxa)
                RETURNING id, numero
            ");

            $stmt->execute([
                'mesa_id' => $mesa_id,
                'usuario_id' => $_SESSION['usuario_id'],
                'cover' => $valor_cover,
                'taxa' => $aplicar_taxa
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
            echo json_encode(['success' => false, 'erro' => 'Erro no banco de dados: ' . $e->getMessage()]);
        } catch (\Exception $e) {
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => 'Erro interno: ' . $e->getMessage()]);
        }
    }

    public function lancarItens()
    {
        header('Content-Type: application/json; charset=utf-8');
        $dados = json_decode(file_get_contents('php://input'), true);

        if (!$dados || empty($dados['itens'])) {
            echo json_encode(['success' => true, 'mensagem' => 'Nenhum item novo.']);
            return;
        }

        $comanda_id = $dados['comanda_id'];
        $itens = $dados['itens'];
        $cartao = $dados['cartao'] ?? '1';

        try {
            $db = Database::getInstance();
            $db->beginTransaction();

            $stmtProduto = $db->prepare("SELECT nome, preco, setor_producao FROM produtos WHERE id = :id");
            $stmtInsert = $db->prepare("
                INSERT INTO comanda_itens 
                (comanda_id, produto_id, produto_variacao_id, nome_snapshot, quantidade, preco_unitario, criado_por, status, entregue_em, identificador_comanda) 
                VALUES (:comanda_id, :produto_id, :variacao_id, :nome, :qtd, :preco, :criado_por, :status, :entregue_em, :cartao)
                RETURNING id
            ");
            $stmtComp = $db->prepare("
                INSERT INTO comanda_item_complementos (comanda_item_id, complemento_id, nome_snapshot, preco_adicional) 
                VALUES (:item_id, :comp_id, :nome, :preco)
            ");

            foreach ($itens as $item) {
                $stmtProduto->execute(['id' => $item['id']]);
                $produtoDb = $stmtProduto->fetch();

                // Define o status (direto -> entregue, cozinha/bar -> pendente)
                $statusInicial = ($produtoDb['setor_producao'] === 'direto') ? 'entregue' : 'pendente';
                $dataEntrega = ($statusInicial === 'entregue') ? date('Y-m-d H:i:s') : null;

                $stmtInsert->execute([
                    'comanda_id' => $comanda_id,
                    'produto_id' => $item['id'],
                    'variacao_id' => $item['variacao_id'] ?? null,
                    'nome' => $item['nome'],
                    'qtd' => $item['quantidade'],
                    'preco' => $item['preco'], // Preço já com adicionais calculados na tela
                    'criado_por' => $_SESSION['usuario_id'],
                    'status' => $statusInicial,
                    'entregue_em' => $dataEntrega,
                    'cartao' => $cartao
                ]);

                $novoItemId = $stmtInsert->fetchColumn();

                if (!empty($item['complementos'])) {
                    foreach ($item['complementos'] as $comp) {
                        $stmtComp->execute([
                            'item_id' => $novoItemId,
                            'comp_id' => $comp['id'],
                            'nome' => $comp['nome'],
                            'preco' => $comp['preco']
                        ]);
                    }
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

        if (!$dados || empty($dados['comanda_id'])) {
            http_response_code(400);
            echo json_encode(['success' => false, 'erro' => 'Dados inválidos.']);
            return;
        }

        if ($dados['valor'] <= 0) {
            http_response_code(400);
            echo json_encode(['success' => false, 'erro' => 'O valor do pagamento deve ser maior que zero.']);
            return;
        }

        $forma = $dados['forma_pagamento'] ?? '';
        $autorizacao = trim($dados['autorizacao'] ?? '');

        if (in_array($forma, ['credito', 'debito']) && $autorizacao === '') {
            http_response_code(400);
            echo json_encode(['success' => false, 'erro' => 'Informe o número do comprovante (NSU) para pagamentos em cartão.']);
            return;
        }

        try {
            $db = Database::getInstance();

            // Trava: não permite fechar se houver itens em produção
            $stmtPend = $db->prepare("SELECT COUNT(*) FROM comanda_itens WHERE comanda_id = :id AND status IN ('pendente', 'em_preparo')");
            $stmtPend->execute(['id' => $dados['comanda_id']]);
            if ($stmtPend->fetchColumn() > 0) {
                http_response_code(400);
                echo json_encode(['success' => false, 'erro' => 'Existem itens em produção. Cancele-os antes de fechar a conta.']);
                return;
            }

            // Insere o pagamento com o NSU/comprovante
            $stmt = $db->prepare("
                INSERT INTO pagamentos 
                (comanda_id, forma_pagamento, valor, valor_recebido, autorizacao, registrado_por, identificador_comanda) 
                VALUES (:comanda_id, :forma, :valor, :recebido, :autorizacao, :registrado_por, :cartao)
            ");

            $stmt->execute([
                'comanda_id'     => $dados['comanda_id'],
                'forma'          => $forma,
                'valor'          => $dados['valor'],
                'recebido'       => $dados['valor_recebido'],
                'autorizacao'    => $autorizacao !== '' ? substr($autorizacao, 0, 100) : null,
                'registrado_por' => $_SESSION['usuario_id'],
                'cartao'         => $dados['cartao'] ?? 'TODOS'
            ]);

            // Verifica se o trigger do banco fechou a comanda
            $stmtStatus = $db->prepare("SELECT status FROM comandas WHERE id = :id");
            $stmtStatus->execute(['id' => $dados['comanda_id']]);
            $statusComanda = $stmtStatus->fetch()['status'];

            echo json_encode(['success' => true, 'fechada' => ($statusComanda === 'fechada')]);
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

    public function cancelarItensEnviados()
    {
        header('Content-Type: application/json; charset=utf-8');
        $json = file_get_contents('php://input');
        $dados = json_decode($json, true);

        if (!$dados || empty($dados['item_ids'])) {
            http_response_code(400);
            echo json_encode(['success' => false, 'erro' => 'Nenhum item selecionado.']);
            return;
        }

        try {
            $db = Database::getInstance();

            // Garante que o recebido é um array válido
            $ids_array = $dados['item_ids'];
            if (is_string($ids_array)) {
                $ids_array = json_decode($ids_array, true);
            }

            if (empty($ids_array) || !is_array($ids_array)) {
                throw new \Exception('IDs de itens inválidos.');
            }

            // Transforma [1, 2, 3] em "1,2,3" para o SQL
            $ids = implode(',', array_map('intval', $ids_array));

            // Atualiza o status no banco
            $stmt = $db->prepare("UPDATE comanda_itens SET status = 'cancelado', cancelado_em = now() WHERE id IN ($ids)");
            $stmt->execute();

            echo json_encode(['success' => true]);
        } catch (\Exception $e) {
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
        }
    }

    public function lancarItemPeso()
    {
        header('Content-Type: application/json; charset=utf-8');
        $dados = json_decode(file_get_contents('php://input'), true);

        if (!$dados || empty($dados['cartao']) || empty($dados['produto_id']) || empty($dados['peso'])) {
            http_response_code(400);
            echo json_encode(['success' => false, 'erro' => 'Dados incompletos.']);
            return;
        }

        try {
            $db = Database::getInstance();
            $cartao = $dados['cartao'];

            // TRAVA: Verifica se o caixa está aberto
            $caixaModel = new \App\Models\Caixa();
            $sessao = $caixaModel->getSessaoAberta();
            if (!$sessao) {
                http_response_code(403);
                echo json_encode(['success' => false, 'erro' => 'O caixa está FECHADO. Abra o caixa antes de lançar itens na balança.']);
                return;
            }

            // 1. Procura uma comanda aberta para este cartão
            $stmtCom = $db->prepare("SELECT id FROM comandas WHERE cartao_numero = :cartao AND status = 'aberta' LIMIT 1");
            $stmtCom->execute(['cartao' => $cartao]);
            $comanda_id = $stmtCom->fetchColumn();

            // 2. Se não existir, cria a comanda virtual do cartão
            if (!$comanda_id) {
                $stmtNova = $db->prepare("
                    INSERT INTO comandas (estabelecimento_id, cartao_numero, usuario_abertura_id, status) 
                    VALUES (1, :cartao, :usuario, 'aberta') RETURNING id
                ");
                $stmtNova->execute(['cartao' => $cartao, 'usuario' => $_SESSION['usuario_id']]);
                $comanda_id = $stmtNova->fetchColumn();
            }

            // 3. Busca o produto
            $stmtProd = $db->prepare("SELECT nome, preco FROM produtos WHERE id = :id");
            $stmtProd->execute(['id' => $dados['produto_id']]);
            $produto = $stmtProd->fetch();

            // 4. Lança o item na comanda (seja virtual ou vinculada)
            $stmt = $db->prepare("
                INSERT INTO comanda_itens 
                (comanda_id, produto_id, nome_snapshot, quantidade, preco_unitario, criado_por, status, entregue_em, identificador_comanda) 
                VALUES (:comanda_id, :produto_id, :nome, :qtd, :preco, :criado_por, 'entregue', now(), :cartao)
            ");

            $stmt->execute([
                'comanda_id' => $comanda_id,
                'produto_id' => $dados['produto_id'],
                'nome' => $produto['nome'] . ' (Kg)',
                'qtd' => $dados['peso'],
                'preco' => $produto['preco'],
                'criado_por' => $_SESSION['usuario_id'],
                'cartao' => $cartao
            ]);

            echo json_encode(['success' => true]);
        } catch (\Exception $e) {
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
        }
    }

    public function puxarItensCartao()
    {
        header('Content-Type: application/json; charset=utf-8');
        $dados = json_decode(file_get_contents('php://input'), true);

        try {
            $db = Database::getInstance();
            $cartao = $dados['cartao'];
            $comanda_mesa_id = $dados['comanda_id'];

            // 1. Acha a comanda virtual do cartão
            $stmt = $db->prepare("SELECT id FROM comandas WHERE cartao_numero = :cartao AND status = 'aberta' AND mesa_id IS NULL LIMIT 1");
            $stmt->execute(['cartao' => $cartao]);
            $comanda_virtual_id = $stmt->fetchColumn();

            if (!$comanda_virtual_id) {
                echo json_encode(['success' => true, 'msg' => 'Nenhum item pendente na balança para este cartão.']);
                return;
            }

            // 2. Move os itens para a comanda da mesa
            $stmtMove = $db->prepare("UPDATE comanda_itens SET comanda_id = :mesa_id WHERE comanda_id = :virtual_id");
            $stmtMove->execute(['mesa_id' => $comanda_mesa_id, 'virtual_id' => $comanda_virtual_id]);

            // 3. Cancela a comanda virtual (para não ficar sujando o sistema)
            $stmtFecha = $db->prepare("UPDATE comandas SET status = 'cancelada' WHERE id = :id");
            $stmtFecha->execute(['id' => $comanda_virtual_id]);

            echo json_encode(['success' => true, 'msg' => 'Itens da balança foram transferidos para a mesa!']);
        } catch (\Exception $e) {
            http_response_code(500);
            echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
        }
    }

    public function aplicarDesconto()
    {
        header('Content-Type: application/json; charset=utf-8');
        $dados = json_decode(file_get_contents('php://input'), true);

        if (!isset($dados['comanda_id']) || !isset($dados['desconto'])) {
            echo json_encode(['success' => false, 'erro' => 'Dados inválidos.']);
            return;
        }

        try {
            $db = Database::getInstance();

            // Atualiza o desconto
            $stmt = $db->prepare("UPDATE comandas SET desconto = :desc WHERE id = :id");
            $stmt->execute(['desc' => $dados['desconto'], 'id' => $dados['comanda_id']]);

            // Força o recálculo do total
            $db->prepare("SELECT fn_recalc_comanda(:id)")->execute(['id' => $dados['comanda_id']]);

            echo json_encode(['success' => true]);
        } catch (\Exception $e) {
            echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
        }
    }
}
