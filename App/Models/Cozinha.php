<?php
namespace App\Models;

use Core\Database;

class Cozinha {
    private $db;

    public function __construct() {
        $this->db = Database::getInstance();
    }

    public function listarFila() {
        // Busca itens pendentes, em preparo ou prontos, com dados da mesa/comanda
        $stmt = $this->db->prepare("
            SELECT ci.id, ci.nome_snapshot, ci.quantidade, ci.observacao, ci.status, 
                   ci.criado_em, c.numero AS comanda_numero, m.numero AS mesa_numero
            FROM comanda_itens ci
            JOIN comandas c ON c.id = ci.comanda_id
            LEFT JOIN mesas m ON m.id = c.mesa_id
            WHERE ci.status IN ('pendente', 'em_preparo', 'pronto')
              AND ci.excluido_em IS NULL
            ORDER BY ci.criado_em ASC
        ");
        $stmt->execute();
        return $stmt->fetchAll();
    }
}