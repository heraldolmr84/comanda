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

        if (!$comanda)
            die("Erro: Não há comanda aberta para esta mesa.");

        $cardapio = $comandaModel->buscarCardapio(1);

        $db = \Core\Database::getInstance();
        // 1. Busca os itens já lançados
        $stmt = $db->prepare("
            SELECT ci.id as item_id, ci.produto_id as id, ci.produto_variacao_id as variacao_id, 
                   ci.nome_snapshot as nome, ci.preco_unitario as preco, ci.quantidade
            FROM comanda_itens ci
            WHERE ci.comanda_id = :comanda_id AND ci.status != 'cancelado'
        ");
        $stmt->execute(['comanda_id' => $comanda['id']]);
        $itens = $stmt->fetchAll();

        // 2. Busca os complementos de cada item
        $stmtComp = $db->prepare("
            SELECT complemento_id as id, nome_snapshot as nome, preco_adicional as preco 
            FROM comanda_item_complementos 
            WHERE comanda_item_id = :item_id
        ");

        foreach ($itens as &$item) {
            $stmtComp->execute(['item_id' => $item['item_id']]);
            $item['complementos'] = $stmtComp->fetchAll();
            $compIds = array_column($item['complementos'], 'id');
            sort($compIds);
            $item['assinatura'] = $item['id'] . '_' . ($item['variacao_id'] ?? 'null') . '_' . implode(',', $compIds);

            // ESSAS DUAS LINHAS SÃO NOVAS:
            $item['qtd_enviada'] = (float) $item['quantidade'];
            $item['qtd_nova'] = 0;
        }

        $itensExistentes = $itens;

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
        $pagamentos_cartao = $stmtPagCartao->fetchAll(\PDO::FETCH_KEY_PAIR);

        // Calcula o total de itens da comanda para achar a proporção
        $total_itens_comanda = 0;
        foreach ($itens as $i) {
            $total_itens_comanda += $i['total_cartao'];
        }

        // Pega a soma da taxa + cover para ratear
        $encargos_comanda = $comanda['taxa_servico'] + $comanda['couvert_artistico'];

        $cartoes_abertos = [];
        foreach ($itens as $item) {
            $id_cartao = $item['identificador_comanda'] ?? '1';
            $pago_no_cartao = $pagamentos_cartao[$id_cartao] ?? 0;

            // Lógica do Rateio:
            // Ex: Se o cartão representa 30% do consumo, ele leva 30% dos encargos.
            $proporcao = ($total_itens_comanda > 0) ? ($item['total_cartao'] / $total_itens_comanda) : 0;
            $encargos_cartao = $encargos_comanda * $proporcao;

            $total_cartao_com_encargos = $item['total_cartao'] + $encargos_cartao;
            $saldo_cartao = $total_cartao_com_encargos - $pago_no_cartao;

            if ($saldo_cartao > 0.01) {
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

    public function removerTaxa($comanda_id)
    {
        $db = \Core\Database::getInstance();
        // Desmarca a flag
        $db->prepare("UPDATE comandas SET aplicar_taxa = false WHERE id = :id")->execute(['id' => $comanda_id]);

        // Força o banco a recalcular o total imediatamente
        $db->prepare("SELECT fn_recalc_comanda(:id)")->execute(['id' => $comanda_id]);

        header('Location: ' . BASE_URL . '/comandas/pagar/' . $comanda_id);
        exit;
    }

    public function removerCover($comanda_id)
    {
        $db = \Core\Database::getInstance();
        // Zera o cover
        $db->prepare("UPDATE comandas SET couvert_artistico = 0 WHERE id = :id")->execute(['id' => $comanda_id]);

        // Força o banco a recalcular o total imediatamente
        $db->prepare("SELECT fn_recalc_comanda(:id)")->execute(['id' => $comanda_id]);

        header('Location: ' . BASE_URL . '/comandas/pagar/' . $comanda_id);
        exit;
    }
}