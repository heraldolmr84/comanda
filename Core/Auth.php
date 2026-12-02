<?php
namespace Core;

class Auth {
    // Verifica se está logado, senão chuta para o login
    public static function check() {
        if (!isset($_SESSION['usuario_id'])) {
            header('Location: ' . BASE_URL . '/auth');
            exit;
        }
    }

    // Verifica se tem permissão (ex: só admin pode ver cardápio)
    public static function requireRole($roles) {
        self::check();
        if (!in_array($_SESSION['usuario_perfil'], $roles)) {
            die("Acesso negado. Você não tem permissão para acessar esta página.");
        }
    }
}