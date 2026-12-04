<?php
namespace App\Controllers;

use App\Models\Comanda;

class ComandasController
{

    // A URL vai ser: /comandas/lancar/{mesa_id}
    public function lancar($mesa_id)
    {
        $comandaModel = new Comanda();
        $comanda = $comandaModel->buscarPorMesa($mesa_id);

        if (!$comanda) {
            die("Erro: Não há comanda aberta para esta mesa.");
        }

        $cardapio = $comandaModel->buscarCardapio(1);

        // Busca os itens já lançados (agrupados) trazendo os IDs e se há algo pendente
        $db = \Core\Database::getInstance();
        $stmt = $db->prepare("
            SELECT produto_id as id, produto_variacao_id as variacao_id, nome_snapshot as nome, preco_unitario as preco, 
                   SUM(quantidade) as quantidade, 
                   json_agg(id) as item_ids, 
                   bool_or(status IN ('pendente', 'em_preparo')) as tem_pendente
            FROM comanda_itens 
            WHERE comanda_id = :comanda_id AND status != 'cancelado'
            GROUP BY produto_id, produto_variacao_id, nome_snapshot, preco_unitario
        ");
        $stmt->execute(['comanda_id' => $comanda['id']]);
        $itensExistentes = $stmt->fetchAll();

        require_once __DIR__ . '/../Views/comandas/lancar.php';
    }

    public function pagar($comanda_id)
    {
        $db = \Core\Database::getInstance();

        // Busca a comanda
        $stmt = $db->prepare("SELECT c.*, m.numero AS mesa_numero FROM comandas c LEFT JOIN mesas m ON m.id = c.mesa_id WHERE c.id = :id");
        $stmt->execute(['id' => $comanda_id]);
        $comanda = $stmt->fetch();

        if (!$comanda)
            die("Comanda não encontrada.");

        if ($comanda['status'] === 'fechada') {
            header('Location: ' . BASE_URL . '/');
            exit;
        }

        // Verifica itens pendentes na cozinha
        $stmtPend = $db->prepare("SELECT COUNT(*) FROM comanda_itens WHERE comanda_id = :id AND status IN ('pendente', 'em_preparo')");
        $stmtPend->execute(['id' => $comanda_id]);
        $tem_itens_pendentes = $stmtPend->fetchColumn() > 0;

        // Busca o total bruto de cada cartão
        $stmtCartoes = $db->prepare("
            SELECT identificador_comanda, SUM(total) as total_cartao
            FROM comanda_itens
            WHERE comanda_id = :id AND status != 'cancelado'
            GROUP BY identificador_comanda
        ");
        $stmtCartoes->execute(['id' => $comanda_id]);
        $itens = $stmtCartoes->fetchAll();

        // Busca o que já foi pago de cada cartão
        $stmtPagCartao = $db->prepare("
            SELECT identificador_comanda, SUM(valor) as pago_cartao
            FROM pagamentos
            WHERE comanda_id = :id AND status = 'confirmado'
            GROUP BY identificador_comanda
        ");
        $stmtPagCartao->execute(['id' => $comanda_id]);
        // Cria um array tipo: ['1' => 50.00, '2' => 70.00]
        $pagamentos_cartao = $stmtPagCartao->fetchAll(\PDO::FETCH_KEY_PAIR);

        // Calcula o saldo de cada cartão
        $cartoes_abertos = [];
        foreach ($itens as $item) {
            $id_cartao = $item['identificador_comanda'] ?? '1';
            $pago_no_cartao = $pagamentos_cartao[$id_cartao] ?? 0;
            $saldo_cartao = $item['total_cartao'] - $pago_no_cartao;

            if ($saldo_cartao > 0.01) { // Se ainda tem saldo (margem de erro de centavos)
                $cartoes_abertos[] = [
                    'identificador' => $id_cartao,
                    'saldo' => $saldo_cartao
                ];
            }
        }

        // Busca todos os pagamentos realizados para o histórico
        $stmtPag = $db->prepare("SELECT * FROM pagamentos WHERE comanda_id = :id AND status = 'confirmado' ORDER BY criado_em DESC");
        $stmtPag->execute(['id' => $comanda_id]);
        $pagamentos = $stmtPag->fetchAll();

        $total_pago = 0;
        foreach ($pagamentos as $p) {
            $total_pago += $p['valor'];
        }
        $valor_restante = $comanda['total'] - $total_pago;

        require_once __DIR__ . '/../Views/comandas/pagar.php';
    }
}