<?php
namespace App\Controllers;

use App\Models\Estabelecimento;
use Core\Auth;

class EstabelecimentoController {

    public function __construct() {
        // Apenas gerente e admin (admin tem passe livre no Auth)
        Auth::requireRole(['gerente']);
    }

    public function index() {
        $model = new Estabelecimento();
        $estabelecimento = $model->buscar(1);
        require_once __DIR__ . '/../Views/estabelecimento/index.php';
    }

    public function salvar() {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $nome = trim($_POST['nome'] ?? '');
            if (empty($nome)) {
                header('Location: ' . BASE_URL . '/estabelecimento?erro=nome_obrigatorio');
                exit;
            }

            $dados = $_POST;

            // Upload do logotipo
            $caminhoLogo = $this->processarUploadLogo();
            if ($caminhoLogo) {
                $dados['logo_url'] = $caminhoLogo;
            } else {
                unset($dados['logo_url']); // mantém o atual via COALESCE
            }

            $model = new Estabelecimento();
            $model->atualizar(1, $dados);
        }
        header('Location: ' . BASE_URL . '/estabelecimento?msg=sucesso');
        exit;
    }

    public function removerLogo() {
        $model = new Estabelecimento();
        $model->removerLogo(1);
        header('Location: ' . BASE_URL . '/estabelecimento?msg=logo_removido');
        exit;
    }

    private function processarUploadLogo() {
        if (empty($_FILES['logo']) || $_FILES['logo']['error'] !== UPLOAD_ERR_OK) {
            return null;
        }

        // Limite de 3 MB
        if ($_FILES['logo']['size'] > 3 * 1024 * 1024) {
            return null;
        }

        $extensao = strtolower(pathinfo($_FILES['logo']['name'], PATHINFO_EXTENSION));
        $permitidas = ['jpg', 'jpeg', 'png', 'svg', 'webp'];
        if (!in_array($extensao, $permitidas)) return null;

        $nomeArquivo = 'logo_' . uniqid() . '.' . $extensao;
        $diretorio = __DIR__ . '/../../public/uploads/estabelecimento/';
        if (!is_dir($diretorio)) {
            mkdir($diretorio, 0755, true);
        }

        if (move_uploaded_file($_FILES['logo']['tmp_name'], $diretorio . $nomeArquivo)) {
            return '/uploads/estabelecimento/' . $nomeArquivo;
        }
        return null;
    }
}