<?php
namespace App\Controllers;

use App\Models\Cozinha;

class CozinhaController {
    public function index() {
        $cozinhaModel = new Cozinha();
        $itens = $cozinhaModel->listarFila();
        
        require_once __DIR__ . '/../Views/cozinha/index.php';
    }
}