<?php
namespace App\Models;

use Core\Database;

class Categoria
{
    private $db;

    public function __construct()
    {
        $this->db = Database::getInstance();
    }

    public function listarTodas($estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            SELECT id, nome, ordem 
            FROM categorias 
            WHERE estabelecimento_id = :estab AND excluido_em IS NULL 
            ORDER BY ordem ASC, nome ASC
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        return $stmt->fetchAll();
    }

    public function criar($nome, $estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            INSERT INTO categorias (estabelecimento_id, nome) VALUES (:estab, :nome)
        ");
        return $stmt->execute(['estab' => $estabelecimento_id, 'nome' => $nome]);
    }

    public function excluir($id)
    {
        // Soft delete para não quebrar produtos que já usam essa categoria
        $stmt = $this->db->prepare("UPDATE categorias SET excluido_em = now() WHERE id = :id");
        return $stmt->execute(['id' => $id]);
    }
}