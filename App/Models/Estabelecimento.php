<?php
namespace App\Models;

use Core\Database;

class Estabelecimento
{
    private $db;

    public function __construct()
    {
        $this->db = Database::getInstance();
    }

    public function buscar($id = 1)
    {
        $stmt = $this->db->prepare("
            SELECT * FROM estabelecimentos 
            WHERE id = :id AND excluido_em IS NULL
        ");
        $stmt->execute(['id' => $id]);
        return $stmt->fetch();
    }

    public function atualizar($id, $dados)
    {
        $stmt = $this->db->prepare("
            UPDATE estabelecimentos SET
                nome = :nome,
                razao_social = :razao_social,
                cnpj = :cnpj,
                inscricao_estadual = :inscricao_estadual,
                telefone = :telefone,
                email = :email,
                endereco = :endereco,
                logo_url = COALESCE(:logo_url, logo_url)
            WHERE id = :id
        ");
        return $stmt->execute([
            'nome' => $dados['nome'],
            'razao_social' => $dados['razao_social'] ?? null,
            'cnpj' => $dados['cnpj'] ?? null,
            'inscricao_estadual' => $dados['inscricao_estadual'] ?? null,
            'telefone' => $dados['telefone'] ?? null,
            'email' => $dados['email'] ?? null,
            'endereco' => $dados['endereco'] ?? null,
            'logo_url' => $dados['logo_url'] ?? null,
            'id' => $id
        ]);
    }

    public function removerLogo($id = 1)
    {
        $stmt = $this->db->prepare("UPDATE estabelecimentos SET logo_url = NULL WHERE id = :id");
        return $stmt->execute(['id' => $id]);
    }

    // Auxiliar estático para exibir logo/nome na navbar e no login
    public static function getAtual()
    {
        static $cache = null;
        if ($cache !== null)
            return $cache;

        try {
            $db = Database::getInstance();
            $stmt = $db->query("SELECT nome, logo_url FROM estabelecimentos WHERE id = 1 AND excluido_em IS NULL");
            $cache = $stmt->fetch() ?: ['nome' => 'Comanda Digital', 'logo_url' => null];
        } catch (\Exception $e) {
            $cache = ['nome' => 'Comanda Digital', 'logo_url' => null];
        }
        return $cache;
    }
}