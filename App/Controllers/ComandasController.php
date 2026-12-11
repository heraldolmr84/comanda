<?php

namespace App\Controllers;

use App\Models\Comanda;

class ComandasController
{

    public function __construct()
    {
        \Core\Auth::check(); // Apenas garante que está logado
    }

    // A URL vai ser: /comandas/lancar/{mesa_id}
    public function lancar($mesa_id)
    {

        \Core\Auth::requireRole(['gerente', 'garcom', 'caixa']);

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

        \Core\Auth::requireRole(['gerente', 'garcom', 'caixa']);

        $db = \Core\Database::getInstance();

        $stmt = $db->prepare("
            SELECT c.*, m.numero AS mesa_numero 
            FROM comandas c 
            LEFT JOIN mesas m ON m.id = c.mesa_id 
            WHERE c.id = :id
        ");
        $stmt->execute(['id' => $comanda_id]);
        $comanda = $stmt->fetch();

        if (!$comanda) die("Comanda não encontrada.");
        if ($comanda['status'] === 'fechada') {
            header('Location: ' . BASE_URL . '/');
            exit;
        }

        // TRAVA: Verifica se há itens na cozinha
        $stmtPend = $db->prepare("SELECT COUNT(*) FROM comanda_itens WHERE comanda_id = :id AND status IN ('pendente', 'em_preparo')");
        $stmtPend->execute(['id' => $comanda_id]);
        $tem_itens_pendentes = $stmtPend->fetchColumn() > 0;

        if ($tem_itens_pendentes) {
            // Se houver mesa, volta para a tela de lançamentos dela. Se for balcão, volta para o salão.
            $redirect = $comanda['mesa_id'] ? '/comandas/lancar/' . $comanda['mesa_id'] : '/';
            header('Location: ' . BASE_URL . $redirect . '?erro=pendentes');
            exit;
        }

        // Verifica itens pendentes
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

        // Busca todos os pagamentos feitos
        $stmtPag = $db->prepare("
            SELECT identificador_comanda, SUM(valor) as pago_cartao
            FROM pagamentos
            WHERE comanda_id = :id AND status = 'confirmado'
            GROUP BY identificador_comanda
        ");
        $stmtPag->execute(['id' => $comanda_id]);
        $pagamentos_db = $stmtPag->fetchAll(\PDO::FETCH_KEY_PAIR);

        // Separa o que foi pago em "TODOS" do que foi pago em cartões específicos
        $pago_global_todos = $pagamentos_db['TODOS'] ?? 0;

        // Calcula o total de itens e encargos
        $total_itens_comanda = 0;
        foreach ($itens as $i) {
            $total_itens_comanda += $i['total_cartao'];
        }

        $encargos_comanda = $comanda['taxa_servico'] + $comanda['couvert_artistico'];
        $desconto_comanda = $comanda['desconto'];

        $cartoes_abertos = [];
        foreach ($itens as $item) {
            $id_cartao = $item['identificador_comanda'] ?? '1';
            $pago_direto_cartao = $pagamentos_db[$id_cartao] ?? 0;

            // Proporção deste cartão no total da mesa (ex: 0.5 se for metade)
            $proporcao = ($total_itens_comanda > 0) ? ($item['total_cartao'] / $total_itens_comanda) : 0;

            // Rateia os encargos e o pagamento global para este cartão
            $encargos_cartao = $encargos_comanda * $proporcao;
            $desconto_cartao = $desconto_comanda * $proporcao;

            // Total = Consumo + Encargos - Descontos
            $total_cartao_com_encargos = $item['total_cartao'] + $encargos_cartao - $desconto_cartao;

            $pago_global_rateado = $pago_global_todos * $proporcao;

            $saldo_cartao = $total_cartao_com_encargos - $pago_direto_cartao - $pago_global_rateado;

            if ($saldo_cartao > 0.01) {
                $cartoes_abertos[] = [
                    'identificador' => $id_cartao,
                    'saldo' => $saldo_cartao
                ];
            }
        }

        // Calcula o total pago geral e o saldo restante
        $total_pago = array_sum($pagamentos_db);
        $valor_restante = $comanda['total'] - $total_pago;

        $pagamentos = $stmtPag->fetchAll(); // Apenas para a View (ou podes adaptar)

        // BUSCA OS ITENS PARA O RESUMO DE CONSUMO
        $stmtItens = $db->prepare("
            SELECT nome_snapshot, quantidade, preco_unitario, total, identificador_comanda 
            FROM comanda_itens 
            WHERE comanda_id = :id AND status != 'cancelado' 
            ORDER BY id ASC
        ");
        $stmtItens->execute(['id' => $comanda_id]);
        $itens_consumo = $stmtItens->fetchAll();

        require_once __DIR__ . '/../Views/comandas/pagar.php';
    }

    public function removerTaxa($comanda_id)
    {

        \Core\Auth::requireRole(['gerente', 'caixa']);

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
