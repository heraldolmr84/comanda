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

        public function criar($dados) {
        $controla = isset($dados['controla_estoque']) ? 'true' : 'false';
        $por_peso = isset($dados['vende_por_peso']) ? 'true' : 'false';
        $destaque = isset($dados['destaque']) ? 'true' : 'false';
        
        // Se controla estoque for 'true' e tiver valor, usa o valor. Senão, envia NULL.
        $estoque = ($controla === 'true' && isset($dados['estoque_atual']) && $dados['estoque_atual'] !== '') 
                   ? (float)$dados['estoque_atual'] 
                   : null;

        $stmt = $this->db->prepare("
            INSERT INTO produtos (
                estabelecimento_id, categoria_id, nome, preco, 
                controla_estoque, estoque_atual, vende_por_peso, 
                tempo_preparo_min, destaque, imagem_url
            ) VALUES (
                1, :cat, :nome, :preco, 
                :controla, :estoque, :por_peso, 
                :tempo, :destaque, :imagem
            )
        ");
        
        return $stmt->execute([
            'cat'       => $dados['categoria_id'],
            'nome'      => $dados['nome'],
            'preco'     => $dados['preco'],
            'controla'  => $controla, // Envia 'true' ou 'false'
            'estoque'   => $estoque,
            'por_peso'  => $por_peso, // Envia 'true' ou 'false'
            'tempo'     => !empty($dados['tempo_preparo_min']) ? (int)$dados['tempo_preparo_min'] : null,
            'destaque'  => $destaque, // Envia 'true' ou 'false'
            'imagem'    => !empty($dados['imagem_url']) ? trim($dados['imagem_url']) : null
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

    public function adicionarVariacao($produto_id, $nome, $preco)
    {
        $stmt = $this->db->prepare("INSERT INTO produto_variacoes (produto_id, nome, preco) VALUES (:prod, :nome, :preco)");
        return $stmt->execute(['prod' => $produto_id, 'nome' => $nome, 'preco' => $preco]);
    }

    public function listarVariacoes($produto_id)
    {
        $stmt = $this->db->prepare("SELECT id, nome, preco FROM produto_variacoes WHERE produto_id = :prod AND excluido_em IS NULL");
        $stmt->execute(['prod' => $produto_id]);
        return $stmt->fetchAll();
    }
}