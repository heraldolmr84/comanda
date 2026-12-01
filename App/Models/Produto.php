<?php
namespace App\Models;

use Core\Database;

class Produto
{
    private $db;

    public function __construct()
    {
        $this->db = Database::getInstance();
    }

    public function listarTodos($estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            SELECT p.id, p.nome, p.preco, p.disponivel, c.nome AS categoria_nome 
            FROM produtos p
            JOIN categorias c ON c.id = p.categoria_id
            WHERE p.estabelecimento_id = :estab AND p.excluido_em IS NULL
            ORDER BY c.nome ASC, p.nome ASC
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        return $stmt->fetchAll();
    }

    public function criar($categoria_id, $nome, $preco, $estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            INSERT INTO produtos (estabelecimento_id, categoria_id, nome, preco) 
            VALUES (:estab, :cat, :nome, :preco)
        ");
        return $stmt->execute([
            'estab' => $estabelecimento_id,
            'cat' => $categoria_id,
            'nome' => $nome,
            'preco' => $preco
        ]);
    }

    public function alternarDisponibilidade($id)
    {
        // O produto não é apagado, apenas marcado como indisponível (esgotado)
        $stmt = $this->db->prepare("UPDATE produtos SET disponivel = NOT disponivel WHERE id = :id");
        return $stmt->execute(['id' => $id]);
    }

    public function excluir($id)
    {
        $stmt = $this->db->prepare("UPDATE produtos SET excluido_em = now() WHERE id = :id");
        return $stmt->execute(['id' => $id]);
    }
}