<?php

namespace Core;

class Auth
{
    public static function check()
    {
        if (!isset($_SESSION['usuario_id'])) {
            header('Location: ' . BASE_URL . '/auth');
            exit;
        }
    }

    // Verifica se o usuário tem a permissão exigida
    public static function requireRole($roles)
    {
        self::check();

        $perfil = $_SESSION['usuario_perfil'] ?? '';

        // Admin tem passe livre em tudo
        if ($perfil === 'admin') {
            return true;
        }

        if (!in_array($perfil, $roles)) {
            // Página de erro amigável
            die('<div style="text-align:center; margin-top:50px; font-family:sans-serif;">
                    <h1>Acesso Negado</h1>
                    <p>Você não tem permissão para acessar esta página.</p>
                    <a href="' . BASE_URL . '/">Voltar para o Salão</a>
                 </div>');
        }
    }
}
