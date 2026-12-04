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
        $categoriasPais = $catModel->listarPais(1); // NOVO AQUI
        $produtos = $prodModel->listarTodos(1);

        require_once __DIR__ . '/../Views/cardapio/index.php';
    }

    public function salvarCategoria()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST' && !empty($_POST['nome'])) {
            $catModel = new Categoria();
            try {
                $catModel->criar(trim($_POST['nome']), $_POST['categoria_pai_id'] ?? null);
            } catch (\Exception $e) {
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

    // Função auxiliar para fazer o upload
    private function processarUpload()
    {
        if (isset($_FILES['imagem']) && $_FILES['imagem']['error'] === UPLOAD_ERR_OK) {
            $extensao = pathinfo($_FILES['imagem']['name'], PATHINFO_EXTENSION);
            // Gera um nome único para evitar conflitos
            $nomeArquivo = uniqid('prod_') . '.' . $extensao;
            $diretorio = __DIR__ . '/../../public/uploads/produtos/';

            if (move_uploaded_file($_FILES['imagem']['tmp_name'], $diretorio . $nomeArquivo)) {
                // Retorna o caminho relativo para salvar no banco
                return '/uploads/produtos/' . $nomeArquivo;
            }
        }
        return null; // Se não enviou imagem ou deu erro
    }

    public function salvarProduto()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $dados = $_POST;

            // Trata o preço (converte vírgula para ponto)
            $dados['preco'] = str_replace(',', '.', $_POST['preco']);

            // Processa o upload
            $caminhoImagem = $this->processarUpload();
            if ($caminhoImagem) {
                $dados['imagem_url'] = $caminhoImagem;
            }

            $prodModel = new Produto();
            $prodModel->criar($dados);
        }
        header('Location: ' . BASE_URL . '/cardapio');
        exit;
    }

    public function editarProduto()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $dados = $_POST;
            $dados['preco'] = str_replace(',', '.', $_POST['preco']);

            // Processa o upload
            $caminhoImagem = $this->processarUpload();
            if ($caminhoImagem) {
                $dados['imagem_url'] = $caminhoImagem; // Atualiza a imagem
            } else {
                // Se não enviou nova imagem, precisamos manter a antiga. 
                // O ideal é buscar do banco, mas para simplificar, o Model deve ignorar se for nulo.
                unset($dados['imagem_url']);
            }

            $prodModel = new Produto();
            $prodModel->atualizar($dados);
        }
        header('Location: ' . BASE_URL . '/cardapio');
        exit;
    }

    public function salvarVariacao()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $produto_id = (int) $_POST['produto_id'];
            $nome = trim($_POST['nome']);
            $preco = str_replace(',', '.', $_POST['preco']);

            if ($produto_id > 0 && !empty($nome) && is_numeric($preco)) {
                $prodModel = new Produto();
                try {

                    $controla = isset($_POST['controla_estoque_var']);
                    $estoque = ($controla && !empty($_POST['estoque_var'])) ? (float) $_POST['estoque_var'] : null;

                    $prodModel->adicionarVariacao($produto_id, $nome, $preco, $controla, $estoque);

                    // Se for requisição AJAX (Fetch), responde com JSON
                    if (!empty($_SERVER['HTTP_X_REQUESTED_WITH']) && strtolower($_SERVER['HTTP_X_REQUESTED_WITH']) == 'xmlhttprequest') {
                        header('Content-Type: application/json');
                        echo json_encode(['success' => true, 'nome' => $nome, 'preco' => $preco, 'estoque' => $estoque, 'controla' => $controla]);
                        exit;
                    }
                } catch (\Exception $e) {
                    if (!empty($_SERVER['HTTP_X_REQUESTED_WITH'])) {
                        header('Content-Type: application/json');
                        echo json_encode(['success' => false, 'erro' => $e->getMessage()]);
                        exit;
                    }
                }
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