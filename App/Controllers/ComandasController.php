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

        // BUSCA OS ITENS JÁ LANÇADOS NESTA COMANDA
        $db = \Core\Database::getInstance();
        $stmt = $db->prepare("
            SELECT produto_id as id, produto_variacao_id as variacao_id, nome_snapshot as nome, preco_unitario as preco, SUM(quantidade) as quantidade 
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

        $stmt = $db->prepare("
            SELECT c.*, m.numero AS mesa_numero 
            FROM comandas c 
            LEFT JOIN mesas m ON m.id = c.mesa_id 
            WHERE c.id = :id
        ");
        $stmt->execute(['id' => $comanda_id]);
        $comanda = $stmt->fetch();

        if (!$comanda) {
            die("Comanda não encontrada.");
        }

        require_once __DIR__ . '/../Views/comandas/pagar.php';
    }
}