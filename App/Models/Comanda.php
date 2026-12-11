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
        $stmt = $this->db->prepare("
            SELECT p.*, cat.nome AS categoria, pai.nome AS categoria_pai
            FROM produtos p
            JOIN categorias cat ON cat.id = p.categoria_id
            LEFT JOIN categorias pai ON pai.id = cat.categoria_pai_id
            WHERE p.estabelecimento_id = :estab 
              AND p.ativo = true AND p.disponivel = true AND p.excluido_em IS NULL
            ORDER BY COALESCE(pai.nome, cat.nome), cat.nome, p.nome
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        $produtos = $stmt->fetchAll();

        // Para cada produto, busca variações e complementos
        $stmtVar = $this->db->prepare("SELECT id, nome, preco, controla_estoque, estoque_atual FROM produto_variacoes WHERE produto_id = :id AND ativo = true AND excluido_em IS NULL ORDER BY ordem");

        // Query para buscar os grupos e complementos
        $stmtComp = $this->db->prepare("
            SELECT g.id as grupo_id, g.nome as grupo_nome, g.min_escolhas, g.max_escolhas, g.obrigatorio, g.regra_calculo,
                   c.id as complemento_id, c.nome as complemento_nome, c.preco_adicional
            FROM produto_grupos_complementos pgc
            JOIN grupos_complementos g ON g.id = pgc.grupo_complemento_id
            LEFT JOIN complementos c ON c.grupo_id = g.id AND c.ativo = true AND c.excluido_em IS NULL
            WHERE pgc.produto_id = :id AND g.ativo = true AND g.excluido_em IS NULL
            ORDER BY pgc.ordem, g.ordem, c.ordem
        ");

        foreach ($produtos as &$prod) {
            // 1. Busca e trata as variações
            $stmtVar->execute(['id' => $prod['id']]);
            $variacoes = $stmtVar->fetchAll();
            foreach ($variacoes as &$v) {
                $v['controla_estoque'] = ($v['controla_estoque'] === 't' || $v['controla_estoque'] === true);
                $v['estoque_atual'] = $v['controla_estoque'] ? (float)($v['estoque_atual'] ?? 0) : null;
            }
            $prod['variacoes'] = $variacoes;

            // 2. Busca e agrupa os complementos
            $stmtComp->execute(['id' => $prod['id']]);
            $rows = $stmtComp->fetchAll();
            $grupos = [];
            foreach ($rows as $row) {
                if (!$row['grupo_id']) continue;
                if (!isset($grupos[$row['grupo_id']])) {
                    $grupos[$row['grupo_id']] = [
                        'id' => $row['grupo_id'],
                        'nome' => $row['grupo_nome'],
                        'min' => $row['min_escolhas'],
                        'max' => $row['max_escolhas'],
                        'obrigatorio' => $row['obrigatorio'] === 't',
                        'regra' => $row['regra_calculo'],
                        'itens' => []
                    ];
                }
                if ($row['complemento_id']) {
                    $grupos[$row['grupo_id']]['itens'][] = [
                        'id' => $row['complemento_id'],
                        'nome' => $row['complemento_nome'],
                        'preco' => (float)$row['preco_adicional']
                    ];
                }
            }
            $prod['grupos_complementos'] = array_values($grupos);

            // 3. AQUI ESTÁ A MÁGICA DA PROMOÇÃO E DO HAPPY HOUR
            $is_promo = ($prod['em_promocao'] === 't' || $prod['em_promocao'] === true || $prod['em_promocao'] === '1' || $prod['em_promocao'] === 1);

            if ($is_promo && !empty($prod['valor_promocao'])) {
                $aplicar_promo = true;

                // Se a promoção tiver horário definido, valida se estamos dentro do horário
                if (!empty($prod['promo_hora_inicio']) && !empty($prod['promo_hora_fim'])) {
                    $agora = date('H:i:s');
                    $inicio = date('H:i:s', strtotime($prod['promo_hora_inicio']));
                    $fim = date('H:i:s', strtotime($prod['promo_hora_fim']));

                    // Se o horário de início é menor que o de fim (ex: 17:00 às 20:00)
                    if ($inicio <= $fim) {
                        $aplicar_promo = ($agora >= $inicio && $agora <= $fim);
                    }
                    // Se o horário virar a madrugada (ex: 23:00 às 02:00)
                    else {
                        $aplicar_promo = ($agora >= $inicio || $agora <= $fim);
                    }
                }

                if ($aplicar_promo) {
                    $preco_original = (float)$prod['preco'];
                    $valor_promo = (float)$prod['valor_promocao'];

                    if ($prod['tipo_promocao'] === 'porcentagem') {
                        $desconto = $preco_original * ($valor_promo / 100);
                        $prod['preco'] = round($preco_original - $desconto, 2);
                    } else {
                        $prod['preco'] = $valor_promo;
                    }

                    // Marca para a tela do garçom que a promo está ativa AGORA
                    $prod['promo_ativa_agora'] = true;
                    $prod['is_happy_hour'] = (!empty($prod['promo_hora_inicio']) && !empty($prod['promo_hora_fim']));
                }
            }
        }

        return $produtos;
    }
}
