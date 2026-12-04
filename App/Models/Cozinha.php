<?php
namespace App\Models;

use Core\Database;

class Cozinha
{
    private $db;

    public function __construct()
    {
        $this->db = Database::getInstance();
    }

    public function listarFila($setor = 'cozinha')
    {
        $stmt = $this->db->prepare("
            SELECT ci.id, ci.nome_snapshot, ci.quantidade, ci.observacao, ci.status, 
                   c.numero AS comanda_numero, m.numero AS mesa_numero,
                   EXTRACT(EPOCH FROM (now() - ci.criado_em))/60 AS minutos_espera
            FROM comanda_itens ci
            JOIN comandas c ON c.id = ci.comanda_id
            LEFT JOIN mesas m ON m.id = c.mesa_id
            JOIN produtos p ON p.id = ci.produto_id
            WHERE ci.status IN ('pendente', 'em_preparo', 'pronto')
              AND ci.excluido_em IS NULL
              AND p.setor_producao = :setor
            ORDER BY ci.criado_em ASC
        ");
        $stmt->execute(['setor' => $setor]);
        return $stmt->fetchAll();
    }
}