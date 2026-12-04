<?php
namespace App\Models;

use Core\Database;
use PDO;

class Mesa
{
    private $db;

    public function __construct()
    {
        $this->db = Database::getInstance();
    }

    public function listarTodas($estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            SELECT m.id, m.numero, m.status, m.capacidade,
                   c.id AS comanda_aberta_id, c.total
            FROM mesas m
            LEFT JOIN comandas c ON c.mesa_id = m.id AND c.status IN ('aberta', 'aguardando_pagamento')
            WHERE m.estabelecimento_id = :estab AND m.excluido_em IS NULL
            ORDER BY 
                NULLIF(regexp_replace(m.numero, '\D', '', 'g'), '')::int ASC NULLS LAST, 
                m.numero ASC
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        return $stmt->fetchAll();
    }

    public function criar($numero, $capacidade, $estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            INSERT INTO mesas (estabelecimento_id, numero, capacidade) 
            VALUES (:estab, :numero, :capacidade)
        ");
        return $stmt->execute([
            'estab' => $estabelecimento_id,
            'numero' => $numero,
            'capacidade' => $capacidade
        ]);
    }

    public function excluir($id)
    {
        // Em vez de deletar do banco (o que quebraria o histórico), fazemos um soft delete
        $stmt = $this->db->prepare("UPDATE mesas SET excluido_em = now() WHERE id = :id AND status = 'livre'");
        return $stmt->execute(['id' => $id]);
    }
}