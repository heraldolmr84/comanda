<?php
namespace Core;

class View {
    public static function render($caminho, array $dados = []) {
        extract($dados, EXTR_SKIP);
        require __DIR__ . '/../App/Views/' . $caminho . '.php';
    }
}