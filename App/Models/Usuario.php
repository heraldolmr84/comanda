<?php
namespace App\Models;

use Core\Database;

class Usuario
{
    private $db;

    public function __construct()
    {
        $this->db = Database::getInstance();
    }

    public function listarTodos($estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            SELECT id, nome, email, perfil, ativo 
            FROM usuarios 
            WHERE estabelecimento_id = :estab AND excluido_em IS NULL
            ORDER BY nome ASC
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        return $stmt->fetchAll();
    }

    public function criar($nome, $email, $senha, $perfil, $estabelecimento_id = 1)
    {
        // Criptografa a senha com BCRYPT (padrão seguro do PHP)
        $senha_hash = password_hash($senha, PASSWORD_DEFAULT);

        $stmt = $this->db->prepare("
            INSERT INTO usuarios (estabelecimento_id, nome, email, senha_hash, perfil) 
            VALUES (:estab, :nome, :email, :senha, :perfil)
        ");

        return $stmt->execute([
            'estab' => $estabelecimento_id,
            'nome' => $nome,
            'email' => $email,
            'senha' => $senha_hash,
            'perfil' => $perfil
        ]);
    }

    public function atualizar($dados)
    {
        // Prepara a query base (sem a senha)
        $sql = "UPDATE usuarios SET nome = :nome, email = :email, perfil = :perfil WHERE id = :id";
        $params = [
            'nome' => $dados['nome'],
            'email' => $dados['email'],
            'perfil' => $dados['perfil'],
            'id' => $dados['id']
        ];

        // Se o usuário digitou uma nova senha, adiciona no SQL e no array
        if (!empty($dados['senha'])) {
            $sql = "UPDATE usuarios SET nome = :nome, email = :email, perfil = :perfil, senha_hash = :senha WHERE id = :id";
            $params['senha'] = password_hash($dados['senha'], PASSWORD_DEFAULT);
        }

        $stmt = $this->db->prepare($sql);
        return $stmt->execute($params);
    }

    public function alternarStatus($id)
    {
        // Em vez de deletar (o que quebraria o histórico de comandas), apenas inativamos
        $stmt = $this->db->prepare("UPDATE usuarios SET ativo = NOT ativo WHERE id = :id");
        return $stmt->execute(['id' => $id]);
    }
}