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
        // 1. Busca todos os produtos (p.* garante todas as colunas, inclusive as de promoção)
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

        // 2. Prepara as queries de variações e complementos
        $stmtVar = $this->db->prepare("
            SELECT id, nome, preco, controla_estoque, estoque_atual,
                   em_promocao, tipo_promocao, valor_promocao, promo_hora_inicio, promo_hora_fim
            FROM produto_variacoes 
            WHERE produto_id = :id AND ativo = true AND excluido_em IS NULL 
            ORDER BY ordem, id
        ");

        $stmtComp = $this->db->prepare("
            SELECT g.id as grupo_id, g.nome as grupo_nome, g.min_escolhas, g.max_escolhas, g.obrigatorio, g.regra_calculo,
                   c.id as complemento_id, c.nome as complemento_nome, c.preco_adicional
            FROM produto_grupos_complementos pgc
            JOIN grupos_complementos g ON g.id = pgc.grupo_complemento_id
            LEFT JOIN complementos c ON c.grupo_id = g.id AND c.ativo = true AND c.excluido_em IS NULL
            WHERE pgc.produto_id = :id AND g.ativo = true AND g.excluido_em IS NULL
            ORDER BY pgc.ordem, g.ordem, c.ordem
        ");

        $agora = date('H:i:s');

        // Função auxiliar para verificar se promoção está ativa no horário
        $promoAtivaNoHorario = function ($inicio, $fim) use ($agora) {
            if (empty($inicio) || empty($fim))
                return true; // Sem restrição de horário
            $inicioStr = date('H:i:s', strtotime($inicio));
            $fimStr = date('H:i:s', strtotime($fim));
            if ($inicioStr <= $fimStr) {
                return ($agora >= $inicioStr && $agora <= $fimStr);
            } else {
                // Vira a madrugada (ex: 22:00 às 02:00)
                return ($agora >= $inicioStr || $agora <= $fimStr);
            }
        };

        foreach ($produtos as &$prod) {
            // 3. Variações + Promoção individual por variação
            $stmtVar->execute(['id' => $prod['id']]);
            $variacoes = $stmtVar->fetchAll();
            foreach ($variacoes as &$v) {
                $v['controla_estoque'] = ($v['controla_estoque'] === 't' || $v['controla_estoque'] === true);
                $v['estoque_atual'] = $v['controla_estoque'] ? (float) ($v['estoque_atual'] ?? 0) : null;

                $v['promo_ativa_agora'] = false;
                $v['is_happy_hour'] = false;

                $is_promo_var = ($v['em_promocao'] ?? false) === 't' || ($v['em_promocao'] ?? false) === true;
                if ($is_promo_var && !empty($v['valor_promocao'])) {
                    if ($promoAtivaNoHorario($v['promo_hora_inicio'] ?? null, $v['promo_hora_fim'] ?? null)) {
                        $preco_orig = (float) $v['preco'];
                        $val_promo = (float) $v['valor_promocao'];

                        if (($v['tipo_promocao'] ?? '') === 'porcentagem') {
                            $v['preco'] = round($preco_orig - ($preco_orig * ($val_promo / 100)), 2);
                        } else {
                            $v['preco'] = $val_promo;
                        }

                        $v['promo_ativa_agora'] = true;
                        $v['is_happy_hour'] = (!empty($v['promo_hora_inicio']) && !empty($v['promo_hora_fim']));
                    }
                }
            }
            unset($v);
            $prod['variacoes'] = $variacoes;

            // 4. Complementos agrupados
            $stmtComp->execute(['id' => $prod['id']]);
            $rows = $stmtComp->fetchAll();
            $grupos = [];
            foreach ($rows as $row) {
                if (!$row['grupo_id'])
                    continue;
                if (!isset($grupos[$row['grupo_id']])) {
                    $grupos[$row['grupo_id']] = [
                        'id' => $row['grupo_id'],
                        'nome' => $row['grupo_nome'],
                        'min' => $row['min_escolhas'],
                        'max' => $row['max_escolhas'],
                        'obrigatorio' => ($row['obrigatorio'] === 't' || $row['obrigatorio'] === true),
                        'regra' => $row['regra_calculo'] ?? 'soma',
                        'itens' => []
                    ];
                }
                if ($row['complemento_id']) {
                    $grupos[$row['grupo_id']]['itens'][] = [
                        'id' => $row['complemento_id'],
                        'nome' => $row['complemento_nome'],
                        'preco' => (float) $row['preco_adicional']
                    ];
                }
            }
            $prod['grupos_complementos'] = array_values($grupos);

            // 5. Promoção do Produto Pai (somente se NÃO houver variações)
            $prod['promo_ativa_agora'] = false;
            $prod['is_happy_hour'] = false;

            if (empty($prod['variacoes'])) {
                $is_promo = ($prod['em_promocao'] ?? false) === 't' || ($prod['em_promocao'] ?? false) === true;
                if ($is_promo && !empty($prod['valor_promocao'])) {
                    if ($promoAtivaNoHorario($prod['promo_hora_inicio'] ?? null, $prod['promo_hora_fim'] ?? null)) {
                        $preco_original = (float) $prod['preco'];
                        $valor_promo = (float) $prod['valor_promocao'];

                        if (($prod['tipo_promocao'] ?? '') === 'porcentagem') {
                            $desconto = $preco_original * ($valor_promo / 100);
                            $prod['preco'] = round($preco_original - $desconto, 2);
                        } else {
                            $prod['preco'] = $valor_promo;
                        }

                        $prod['promo_ativa_agora'] = true;
                        $prod['is_happy_hour'] = (!empty($prod['promo_hora_inicio']) && !empty($prod['promo_hora_fim']));
                    }
                }
            }
        }
        unset($prod);

        return $produtos;
    }
}
