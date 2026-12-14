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
        // Usa p.* para trazer também as colunas de promoção
        $stmt = $this->db->prepare("
            SELECT p.*, c.nome AS categoria_nome 
            FROM produtos p
            JOIN categorias c ON c.id = p.categoria_id
            WHERE p.estabelecimento_id = :estab AND p.excluido_em IS NULL
            ORDER BY c.nome ASC, p.nome ASC
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        $produtos = $stmt->fetchAll();

        // Busca as variações com os campos de promoção individual
        $stmtVar = $this->db->prepare("
            SELECT id, nome, preco, controla_estoque, estoque_atual,
                   em_promocao, tipo_promocao, valor_promocao, promo_hora_inicio, promo_hora_fim
            FROM produto_variacoes 
            WHERE produto_id = :id AND excluido_em IS NULL 
            ORDER BY id ASC
        ");

        foreach ($produtos as &$prod) {
            $stmtVar->execute(['id' => $prod['id']]);
            $prod['variacoes'] = $stmtVar->fetchAll();
        }
        unset($prod);

        return $produtos;
    }

    public function criar($dados)
    {
        $controla = isset($dados['controla_estoque']) ? 'true' : 'false';
        $por_peso = isset($dados['vende_por_peso']) ? 'true' : 'false';
        $destaque = isset($dados['destaque']) ? 'true' : 'false';
        $em_promocao = isset($dados['em_promocao']) ? 'true' : 'false';

        $estoque = ($controla === 'true' && isset($dados['estoque_atual']) && $dados['estoque_atual'] !== '')
            ? (float) $dados['estoque_atual']
            : null;

        $stmt = $this->db->prepare("
            INSERT INTO produtos (
                estabelecimento_id, categoria_id, nome, preco, 
                controla_estoque, estoque_atual, vende_por_peso, 
                tempo_preparo_min, destaque, imagem_url, setor_producao,
                em_promocao, tipo_promocao, valor_promocao, promo_hora_inicio, promo_hora_fim
            ) VALUES (
                1, :cat, :nome, :preco, 
                :controla, :estoque, :por_peso, 
                :tempo, :destaque, :imagem, :setor,
                :em_promocao, :tipo_promocao, :valor_promocao, :hora_inicio, :hora_fim
            )
        ");

        return $stmt->execute([
            'cat' => $dados['categoria_id'],
            'nome' => $dados['nome'],
            'preco' => $dados['preco'],
            'controla' => $controla,
            'estoque' => $estoque,
            'por_peso' => $por_peso,
            'tempo' => !empty($dados['tempo_preparo_min']) ? (int) $dados['tempo_preparo_min'] : null,
            'destaque' => $destaque,
            'imagem' => !empty($dados['imagem_url']) ? trim($dados['imagem_url']) : null,
            'setor' => $dados['setor_producao'] ?? 'cozinha',
            'em_promocao' => $em_promocao,
            'tipo_promocao' => !empty($dados['tipo_promocao']) ? $dados['tipo_promocao'] : null,
            'valor_promocao' => !empty($dados['valor_promocao']) ? (float) str_replace(',', '.', $dados['valor_promocao']) : 0,
            'hora_inicio' => !empty($dados['promo_hora_inicio']) ? $dados['promo_hora_inicio'] : null,
            'hora_fim' => !empty($dados['promo_hora_fim']) ? $dados['promo_hora_fim'] : null

        ]);
    }

    public function atualizar($dados)
    {
        $controla = isset($dados['controla_estoque']) ? 'true' : 'false';
        $por_peso = isset($dados['vende_por_peso']) ? 'true' : 'false';
        $destaque = isset($dados['destaque']) ? 'true' : 'false';
        $em_promocao = isset($dados['em_promocao']) ? 'true' : 'false';

        $estoque = ($controla === 'true' && isset($dados['estoque_atual']) && $dados['estoque_atual'] !== '')
            ? (float) $dados['estoque_atual']
            : null;

        $stmt = $this->db->prepare("
            UPDATE produtos SET
                categoria_id = :cat,
                nome = :nome,
                preco = :preco,
                controla_estoque = :controla,
                estoque_atual = :estoque,
                vende_por_peso = :por_peso,
                tempo_preparo_min = :tempo,
                destaque = :destaque,
                setor_producao = :setor,
                imagem_url = :imagem,
                em_promocao = :em_promocao,
                tipo_promocao = :tipo_promocao,
                valor_promocao = :valor_promocao,
                promo_hora_inicio = :hora_inicio,
                promo_hora_fim = :hora_fim
            WHERE id = :id
        ");

        return $stmt->execute([
            'cat' => $dados['categoria_id'],
            'nome' => $dados['nome'],
            'preco' => $dados['preco'],
            'controla' => $controla,
            'estoque' => $estoque,
            'por_peso' => $por_peso,
            'tempo' => !empty($dados['tempo_preparo_min']) ? (int) $dados['tempo_preparo_min'] : null,
            'destaque' => $destaque,
            'setor' => $dados['setor_producao'] ?? 'cozinha',
            'imagem' => !empty($dados['imagem_url']) ? trim($dados['imagem_url']) : null,
            'em_promocao' => $em_promocao,
            'tipo_promocao' => !empty($dados['tipo_promocao']) ? $dados['tipo_promocao'] : null,
            'valor_promocao' => !empty($dados['valor_promocao']) ? (float) str_replace(',', '.', $dados['valor_promocao']) : 0,
            'hora_inicio' => !empty($dados['promo_hora_inicio']) ? $dados['promo_hora_inicio'] : null,
            'hora_fim' => !empty($dados['promo_hora_fim']) ? $dados['promo_hora_fim'] : null,
            'id' => $dados['id']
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

    public function adicionarVariacao($produto_id, $nome, $preco, $controla, $estoque, $em_promocao = false, $tipo_promocao = null, $valor_promocao = 0, $hora_inicio = null, $hora_fim = null)
    {
        $stmt = $this->db->prepare("
            INSERT INTO produto_variacoes 
            (produto_id, nome, preco, controla_estoque, estoque_atual,
             em_promocao, tipo_promocao, valor_promocao, promo_hora_inicio, promo_hora_fim) 
            VALUES 
            (:prod, :nome, :preco, :controla, :estoque,
             :em_promo, :tipo_promo, :valor_promo, :hora_inicio, :hora_fim)
        ");

        $stmt->execute([
            'prod' => $produto_id,
            'nome' => $nome,
            'preco' => $preco,
            'controla' => $controla ? 'true' : 'false',
            'estoque' => $controla ? $estoque : null,
            'em_promo' => $em_promocao ? 'true' : 'false',
            'tipo_promo' => $em_promocao ? $tipo_promocao : null,
            'valor_promo' => $em_promocao ? (float) str_replace(',', '.', $valor_promocao) : 0,
            'hora_inicio' => !empty($hora_inicio) ? $hora_inicio : null,
            'hora_fim' => !empty($hora_fim) ? $hora_fim : null
        ]);

        // Retorna o ID da variação recém-criada para o JS conseguir abrir o botão Promo
        return $this->db->lastInsertId();
    }

    public function listarVariacoes($produto_id)
    {
        $stmt = $this->db->prepare("SELECT id, nome, preco FROM produto_variacoes WHERE produto_id = :prod AND excluido_em IS NULL");
        $stmt->execute(['prod' => $produto_id]);
        return $stmt->fetchAll();
    }

    public function atualizarPromocaoVariacao($variacao_id, $em_promocao, $tipo_promocao, $valor_promocao, $hora_inicio, $hora_fim)
    {
        $stmt = $this->db->prepare("
        UPDATE produto_variacoes SET
            em_promocao = :em_promo,
            tipo_promocao = :tipo_promo,
            valor_promocao = :valor_promo,
            promo_hora_inicio = :hora_inicio,
            promo_hora_fim = :hora_fim
        WHERE id = :id
        ");
        return $stmt->execute([
            'em_promo' => $em_promocao ? 'true' : 'false',
            'tipo_promo' => $em_promocao ? $tipo_promocao : null,
            'valor_promo' => $em_promocao ? (float) str_replace(',', '.', $valor_promocao) : 0,
            'hora_inicio' => !empty($hora_inicio) ? $hora_inicio : null,
            'hora_fim' => !empty($hora_fim) ? $hora_fim : null,
            'id' => (int) $variacao_id
        ]);
    }

    public function listarPorPeso($estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            SELECT p.id, p.nome, p.preco, c.nome AS categoria
            FROM produtos p
            JOIN categorias c ON c.id = p.categoria_id
            WHERE p.estabelecimento_id = :estab 
              AND p.vende_por_peso = true 
              AND p.ativo = true AND p.disponivel = true AND p.excluido_em IS NULL
            ORDER BY c.nome, p.nome
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        return $stmt->fetchAll();
    }
}
