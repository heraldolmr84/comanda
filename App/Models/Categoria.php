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

    // Busca todas as categorias com o nome do seu Pai (para a tabela)
    public function listarTodas($estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            SELECT c.id, c.nome, c.ordem, p.nome AS pai_nome, c.categoria_pai_id
            FROM categorias c
            LEFT JOIN categorias p ON p.id = c.categoria_pai_id
            WHERE c.estabelecimento_id = :estab AND c.excluido_em IS NULL 
            ORDER BY COALESCE(c.categoria_pai_id, c.id), c.nome ASC
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        return $stmt->fetchAll();
    }

    // Busca apenas as categorias Pai (para preencher o select de cadastro)
    public function listarPais($estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            SELECT id, nome FROM categorias 
            WHERE estabelecimento_id = :estab AND categoria_pai_id IS NULL AND excluido_em IS NULL
            ORDER BY nome ASC
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        return $stmt->fetchAll();
    }

    public function criar($nome, $categoria_pai_id = null, $estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            INSERT INTO categorias (estabelecimento_id, nome, categoria_pai_id) 
            VALUES (:estab, :nome, :pai)
        ");
        return $stmt->execute([
            'estab' => $estabelecimento_id,
            'nome' => $nome,
            'pai' => !empty($categoria_pai_id) ? $categoria_pai_id : null
        ]);
    }

    public function atualizar($id, $nome, $categoria_pai_id = null)
    {
        $stmt = $this->db->prepare("UPDATE categorias SET nome = :nome, categoria_pai_id = :pai WHERE id = :id");
        return $stmt->execute([
            'nome' => $nome,
            'pai' => !empty($categoria_pai_id) ? $categoria_pai_id : null,
            'id' => $id
        ]);
    }

    public function excluir($id)
    {
        $stmt = $this->db->prepare("UPDATE categorias SET excluido_em = now() WHERE id = :id");
        return $stmt->execute(['id' => $id]);
    }
}