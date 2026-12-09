<?php
namespace App\Controllers;

use Core\Database;

class AuthController
{

    public function index()
    {
        if (isset($_SESSION['usuario_id'])) {
            header('Location: ' . BASE_URL . '/');
            exit;
        }
        require_once __DIR__ . '/../Views/auth/login.php';
    }

    public function logar()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $email = trim($_POST['email']);
            $senha = $_POST['senha'];

            $db = Database::getInstance();
            $stmt = $db->prepare("SELECT * FROM usuarios WHERE email = :email AND ativo = true AND excluido_em IS NULL");
            $stmt->execute(['email' => $email]);
            $usuario = $stmt->fetch();

            // password_verify checa se a senha bate com o hash do banco
            if ($usuario && password_verify($senha, $usuario['senha_hash'])) {
                $_SESSION['usuario_id'] = $usuario['id'];
                $_SESSION['usuario_nome'] = $usuario['nome'];
                $_SESSION['usuario_perfil'] = $usuario['perfil'];

                header('Location: ' . BASE_URL . '/');
                exit;
            } else {
                $erro = "E-mail ou senha incorretos.";
                require_once __DIR__ . '/../Views/auth/login.php';
            }
        }
    }

    public function sair()
    {
        session_destroy();
        // Redireciona para a tela de login correta
        header('Location: ' . BASE_URL . '/auth');
        exit;
    }
}