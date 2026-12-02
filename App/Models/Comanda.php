<?php
namespace App\Models;

use Core\Database;

class Comanda
{
    private $db;

    public function __construct()
    {
        $this->db = Database::getInstance();
    }

    // Busca os dados da comanda que está aberta para a mesa
    public function buscarPorMesa($mesa_id)
    {
        $stmt = $this->db->prepare("
            SELECT c.id, c.numero, c.total, m.numero AS mesa_numero
            FROM comandas c
            JOIN mesas m ON m.id = c.mesa_id
            WHERE c.mesa_id = :mesa_id AND c.status IN ('aberta', 'aguardando_pagamento')
        ");
        $stmt->execute(['mesa_id' => $mesa_id]);
        return $stmt->fetch();
    }

    // Busca todos os produtos ativos e disponíveis
    public function buscarCardapio($estabelecimento_id = 1)
    {
        // Busca os produtos
        $stmt = $this->db->prepare("
            SELECT p.*, cat.nome AS categoria
            FROM produtos p
            JOIN categorias cat ON cat.id = p.categoria_id
            WHERE p.estabelecimento_id = :estab 
              AND p.ativo = true AND p.disponivel = true AND p.excluido_em IS NULL
            ORDER BY p.destaque DESC, cat.ordem, p.nome
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        $produtos = $stmt->fetchAll();

        // Para cada produto, busca suas variações
        $stmtVar = $this->db->prepare("SELECT id, nome, preco FROM produto_variacoes WHERE produto_id = :id AND ativo = true AND excluido_em IS NULL ORDER BY ordem");

        foreach ($produtos as &$prod) {
            $stmtVar->execute(['id' => $prod['id']]);
            $prod['variacoes'] = $stmtVar->fetchAll();
        }

        return $produtos;
    }
}