<?php
namespace App\Controllers;

use App\Models\Categoria;
use App\Models\Produto;

class CardapioController
{

    public function index()
    {
        $catModel = new Categoria();
        $prodModel = new Produto();

        $categorias = $catModel->listarTodas(1);
        $produtos = $prodModel->listarTodos(1);

        require_once __DIR__ . '/../Views/cardapio/index.php';
    }

    public function salvarCategoria()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST' && !empty($_POST['nome'])) {
            $catModel = new Categoria();
            try {
                $catModel->criar(trim($_POST['nome']));
            } catch (\Exception $e) {
                // Erro de nome duplicado
            }
        }
        header('Location: ' . BASE_URL . '/cardapio');
        exit;
    }

    public function excluirCategoria($id)
    {
        $catModel = new Categoria();
        $catModel->excluir($id);
        header('Location: ' . BASE_URL . '/cardapio');
        exit;
    }

    public function salvarProduto()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $cat_id = (int) $_POST['categoria_id'];
            $nome = trim($_POST['nome']);
            $preco = str_replace(',', '.', $_POST['preco']); // Converte 10,50 para 10.50

            if ($cat_id > 0 && !empty($nome) && is_numeric($preco)) {
                $prodModel = new Produto();
                $prodModel->criar($cat_id, $nome, $preco);
            }
        }
        header('Location: ' . BASE_URL . '/cardapio');
        exit;
    }

    public function statusProduto($id)
    {
        $prodModel = new Produto();
        $prodModel->alternarDisponibilidade($id);
        header('Location: ' . BASE_URL . '/cardapio');
        exit;
    }

    public function excluirProduto($id)
    {
        $prodModel = new Produto();
        $prodModel->excluir($id);
        header('Location: ' . BASE_URL . '/cardapio');
        exit;
    }
}