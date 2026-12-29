<?php

namespace App\Controllers;

use App\Models\Usuario;

class UsuariosController
{

    public function __construct()
    {
        \Core\Auth::requireRole(['gerente']);
    }

    public function index()
    {
        $usuarioModel = new Usuario();
        $usuarios = $usuarioModel->listarTodos(1);
        require_once __DIR__ . '/../Views/usuarios/index.php';
    }

    public function salvar()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $nome = trim($_POST['nome']);
            $email = trim($_POST['email']);
            $senha = $_POST['senha'];
            $perfil = $_POST['perfil'];

            if (empty($nome) || empty($email) || empty($senha)) {
                header('Location: ' . BASE_URL . '/usuarios?erro=campos');
                exit;
            }

            $usuarioModel = new Usuario();
            try {
                $usuarioModel->criar($nome, $email, $senha, $perfil);
                header('Location: ' . BASE_URL . '/usuarios?msg=sucesso');
                exit;
            } catch (\PDOException $e) {
                // 23505 = unique_violation no PostgreSQL
                if ($e->getCode() === '23505') {
                    header('Location: ' . BASE_URL . '/usuarios?erro=email_duplicado');
                } else {
                    error_log('Erro ao cadastrar usuário: ' . $e->getMessage());
                    header('Location: ' . BASE_URL . '/usuarios?erro=generico');
                }
                exit;
            } catch (\Exception $e) {
                error_log('Erro ao cadastrar usuário: ' . $e->getMessage());
                header('Location: ' . BASE_URL . '/usuarios?erro=generico');
                exit;
            }
        }

        header('Location: ' . BASE_URL . '/usuarios');
        exit;
    }

    public function editar()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $usuarioModel = new Usuario();
            try {
                $usuarioModel->atualizar($_POST);
                // Redireciona com uma mensagem de sucesso
                header('Location: ' . BASE_URL . '/usuarios?msg=editado');
                exit;
            } catch (\Exception $e) {
                // Se o e-mail já existir em outro usuário, o banco bloqueia e cai aqui
                $erro = "Erro ao editar: O e-mail já está em uso por outro usuário.";
                $usuarios = $usuarioModel->listarTodos(1);
                require_once __DIR__ . '/../Views/usuarios/index.php';
                return;
            }
        }
        header('Location: ' . BASE_URL . '/usuarios');
        exit;
    }

    public function status($id)
    {
        $usuarioModel = new Usuario();
        $usuarioModel->alternarStatus($id);
        header('Location: ' . BASE_URL . '/usuarios');
        exit;
    }
}
