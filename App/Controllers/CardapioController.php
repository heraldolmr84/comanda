<?php

namespace App\Controllers;

use App\Models\Categoria;
use App\Models\Produto;

class CardapioController
{

    public function __construct()
    {
        \Core\Auth::requireRole(['gerente']);
    }

    public function index()
    {
        $catModel = new Categoria();
        $prodModel = new Produto();
        $compModel = new \App\Models\Complemento();

        $categorias = $catModel->listarTodas(1);
        $categoriasPais = $catModel->listarPais(1); // NOVO AQUI
        $produtos = $prodModel->listarTodos(1);
        $grupos_complementos = $compModel->listarTudo(1);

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
        header('Location: ' . BASE_URL . '/cardapio?tab=categorias');
        exit;
    }

    public function editarCategoria()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $id = (int) $_POST['id'];
            $nome = trim($_POST['nome']);
            $pai_id = !empty($_POST['categoria_pai_id']) ? (int) $_POST['categoria_pai_id'] : null;

            if ($id > 0 && !empty($nome)) {
                $catModel = new Categoria();
                $catModel->atualizar($id, $nome, $pai_id);
            }
        }
        header('Location: ' . BASE_URL . '/cardapio?tab=categorias');
        exit;
    }

    public function excluirCategoria($id)
    {
        $catModel = new Categoria();
        $catModel->excluir($id);
        header('Location: ' . BASE_URL . '/cardapio?tab=categorias');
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
        header('Location: ' . BASE_URL . '/cardapio?tab=produtos');
        exit;
    }

    public function editarProduto()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $dados = $_POST;
            $dados['preco'] = str_replace(',', '.', $_POST['preco']);

            $caminhoImagem = $this->processarUpload();
            if ($caminhoImagem) {
                $dados['imagem_url'] = $caminhoImagem;
            } else {
                unset($dados['imagem_url']);
            }

            $prodModel = new Produto();
            $prodModel->atualizar($dados);

            // SALVAR OS GRUPOS VINCULADOS
            $db = \Core\Database::getInstance();
            $produto_id = $dados['id'];

            // Limpa os vínculos antigos
            $db->prepare("DELETE FROM produto_grupos_complementos WHERE produto_id = :id")->execute(['id' => $produto_id]);

            // Insere os novos
            if (isset($_POST['grupos_vinculados']) && is_array($_POST['grupos_vinculados'])) {
                $stmt = $db->prepare("INSERT INTO produto_grupos_complementos (produto_id, grupo_complemento_id) VALUES (:prod, :grupo)");
                foreach ($_POST['grupos_vinculados'] as $grupo_id) {
                    $stmt->execute(['prod' => $produto_id, 'grupo' => $grupo_id]);
                }
            }
        }
        header('Location: ' . BASE_URL . '/cardapio?tab=produtos');
        exit;
    }

    public function salvarVariacao()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $produto_id = (int) $_POST['produto_id'];
            $nome = trim($_POST['nome']);
            $preco = str_replace(',', '.', $_POST['preco']);

            $controla = isset($_POST['controla_estoque_var']);
            $estoque = ($controla && !empty($_POST['estoque_var']))
                ? (float) str_replace(',', '.', $_POST['estoque_var'])
                : null;

            $em_promocao = isset($_POST['em_promocao_var']);
            $tipo_promocao = $_POST['tipo_promocao_var'] ?? null;
            $valor_promocao = $_POST['valor_promocao_var'] ?? 0;
            $hora_inicio = $_POST['promo_hora_inicio_var'] ?? null;
            $hora_fim = $_POST['promo_hora_fim_var'] ?? null;

            if ($produto_id > 0 && !empty($nome) && is_numeric($preco)) {
                $prodModel = new Produto();
                try {
                    // AQUI ESTÁ O $novoId: captura o retorno do Model
                    $novoId = $prodModel->adicionarVariacao(
                        $produto_id,
                        $nome,
                        $preco,
                        $controla,
                        $estoque,
                        $em_promocao,
                        $tipo_promocao,
                        $valor_promocao,
                        $hora_inicio,
                        $hora_fim
                    );

                    // Se for requisição AJAX (Fetch), responde com JSON
                    if (!empty($_SERVER['HTTP_X_REQUESTED_WITH']) && strtolower($_SERVER['HTTP_X_REQUESTED_WITH']) == 'xmlhttprequest') {
                        header('Content-Type: application/json');
                        echo json_encode([
                            'success' => true,
                            'variacao_id' => $novoId, // <-- Enviado para o JS montar o botão Promo
                            'nome' => $nome,
                            'preco' => $preco,
                            'em_promocao' => $em_promocao,
                            'tipo_promocao' => $tipo_promocao,
                            'valor_promocao' => $valor_promocao,
                            'hora_inicio' => $hora_inicio,
                            'hora_fim' => $hora_fim
                        ]);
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
        header('Location: ' . BASE_URL . '/cardapio?tab=adicionais');
        exit;
    }

    public function salvarPromocaoVariacao()
    {
        header('Content-Type: application/json; charset=utf-8');
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $variacao_id = (int) $_POST['variacao_id'];
            $em_promocao = isset($_POST['em_promocao_var']);
            $tipo_promocao = $_POST['tipo_promocao_var'] ?? null;
            $valor_promocao = $_POST['valor_promocao_var'] ?? 0;
            $hora_inicio = $_POST['promo_hora_inicio_var'] ?? null;
            $hora_fim = $_POST['promo_hora_fim_var'] ?? null;

            $prodModel = new Produto();
            $ok = $prodModel->atualizarPromocaoVariacao($variacao_id, $em_promocao, $tipo_promocao, $valor_promocao, $hora_inicio, $hora_fim);
            echo json_encode(['success' => (bool) $ok]);
            exit;
        }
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

    public function salvarGrupo()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $nome = trim($_POST['nome']);
            $min = (int) $_POST['min_escolhas'];
            $max = (int) $_POST['max_escolhas'];
            $obrigatorio = isset($_POST['obrigatorio']);
            $regra = $_POST['regra_calculo'] ?? 'soma';

            if (!empty($nome) && $max >= $min) {
                $db = \Core\Database::getInstance();
                $stmt = $db->prepare("
                    INSERT INTO grupos_complementos (estabelecimento_id, nome, min_escolhas, max_escolhas, obrigatorio, regra_calculo) 
                    VALUES (1, :nome, :min, :max, :obrig, :regra)
                ");
                $stmt->execute([
                    'nome' => $nome,
                    'min' => $min,
                    'max' => $max,
                    'obrig' => $obrigatorio ? 'true' : 'false',
                    'regra' => $regra
                ]);
            }
        }
        header('Location: ' . BASE_URL . '/cardapio?tab=adicionais');
        exit;
    }

    public function salvarItemComplemento()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $grupo_id = (int) $_POST['grupo_id'];
            $nome = trim($_POST['nome']);
            $preco = str_replace(',', '.', $_POST['preco']);

            if ($grupo_id > 0 && !empty($nome)) {
                $compModel = new \App\Models\Complemento();
                $compModel->criarItem($grupo_id, $nome, $preco);
            }
        }
        header('Location: ' . BASE_URL . '/cardapio?tab=adicionais');
        exit;
    }

    public function editarGrupo()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $id = (int) $_POST['id'];
            $nome = trim($_POST['nome']);
            $min = (int) $_POST['min_escolhas'];
            $max = (int) $_POST['max_escolhas'];
            $obrigatorio = !empty($_POST['obrigatorio']); // Se marcado, vem 'on' ou '1'
            $regra = $_POST['regra_calculo'] ?? 'soma';

            if ($id > 0 && !empty($nome)) {
                $compModel = new \App\Models\Complemento();
                $compModel->atualizarGrupo($id, $nome, $min, $max, $obrigatorio, $regra);
            }
        }
        header('Location: ' . BASE_URL . '/cardapio?tab=adicionais');
        exit;
    }

    public function excluirGrupo($id)
    {
        $compModel = new \App\Models\Complemento();
        $compModel->excluirGrupo($id);
        header('Location: ' . BASE_URL . '/cardapio?tab=adicionais');
        exit;
    }

    public function editarItemComplemento()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $id = (int) $_POST['id'];
            $nome = trim($_POST['nome']);
            $preco = str_replace(',', '.', $_POST['preco']);

            $compModel = new \App\Models\Complemento();
            $compModel->atualizarItem($id, $nome, $preco);
        }
        header('Location: ' . BASE_URL . '/cardapio?tab=adicionais');
        exit;
    }

    public function excluirItemComplemento($id)
    {
        $compModel = new \App\Models\Complemento();
        $compModel->excluirItem($id);
        header('Location: ' . BASE_URL . '/cardapio?tab=adicionais');
        exit;
    }
}
