<?php

namespace App\Controllers;

use App\Models\Cozinha;

class CozinhaController
{

    public function __construct()
    {
        \Core\Auth::requireRole(['gerente', 'garcom', 'cozinha']);
    }

    public function index($setor = 'cozinha')
    {
        $cozinhaModel = new Cozinha();
        $itens = $cozinhaModel->listarFila($setor);

        // Passa o setor para a view saber qual aba está ativa
        $setorAtual = $setor;

        require_once __DIR__ . '/../Views/cozinha/index.php';
    }
}
