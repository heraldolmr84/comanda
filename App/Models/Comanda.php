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
            SELECT p.*, 
                   cat.nome AS categoria_filha, 
                   pai.nome AS categoria_pai
            FROM produtos p
            JOIN categorias cat ON cat.id = p.categoria_id
            LEFT JOIN categorias pai ON pai.id = cat.categoria_pai_id
            WHERE p.estabelecimento_id = :estab 
              AND p.ativo = true AND p.disponivel = true AND p.excluido_em IS NULL
            ORDER BY COALESCE(pai.nome, cat.nome), cat.nome, p.nome
        ");

        $stmt->execute(['estab' => $estabelecimento_id]);
        $produtos = $stmt->fetchAll();

        // Para cada produto, busca suas variações
        $stmtVar = $this->db->prepare("
            SELECT id, nome, preco, controla_estoque, estoque_atual 
            FROM produto_variacoes 
            WHERE produto_id = :id AND ativo = true AND excluido_em IS NULL 
            ORDER BY ordem
        ");

        foreach ($produtos as &$prod) {
            $stmtVar->execute(['id' => $prod['id']]);
            $variacoes = $stmtVar->fetchAll();

            // TRATAMENTO DOS DADOS AQUI
            foreach ($variacoes as &$v) {
                // Converte 't' e 'f' do Postgres para true/false real do PHP
                $v['controla_estoque'] = ($v['controla_estoque'] === 't' || $v['controla_estoque'] === true || $v['controla_estoque'] === '1');
                // Se controla estoque e o valor for nulo, vira 0. Se não controla, vira nulo.
                $v['estoque_atual'] = $v['controla_estoque'] ? (float) ($v['estoque_atual'] ?? 0) : null;
            }
            $prod['variacoes'] = $variacoes;
        }

        // Formata o nome da categoria para exibição
        foreach ($produtos as &$prod) {
            $stmtVar->execute(['id' => $prod['id']]);
            $prod['variacoes'] = $stmtVar->fetchAll();

            $prod['categoria'] = $prod['categoria_pai']
                ? $prod['categoria_pai'] . ' > ' . $prod['categoria_filha']
                : $prod['categoria_filha'];
        }

        return $produtos;
    }
}