<?php

namespace App\Controllers;

use App\Models\Mesa;
use App\Models\Produto;

class BalancaController
{

    public function __construct()
    {
        \Core\Auth::requireRole(['gerente', 'garcom', 'cozinha']);
    }

    public function index()
    {

        $caixaModel = new \App\Models\Caixa();
        $caixa_aberto = $caixaModel->getSessaoAberta() !== false;

        $mesaModel = new Mesa();
        $produtoModel = new Produto();

        // Pega apenas as mesas que estão ocupadas (têm comanda aberta)
        $mesas = $mesaModel->listarTodas(1);
        $mesas = array_filter($mesas, fn($m) => $m['status'] === 'ocupada');

        $produtos = $produtoModel->listarPorPeso(1);

        require_once __DIR__ . '/../Views/balanca/index.php';
    }
}
