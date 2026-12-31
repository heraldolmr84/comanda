<?php

namespace App\Controllers;

use App\Models\Caixa;
use Core\Database;

class CaixaController
{

    public function __construct()
    {
        \Core\Auth::requireRole(['gerente', 'caixa']);
    }

    public function index()
    {
        $caixaModel = new Caixa();
        $sessao = $caixaModel->getSessaoAberta();
        $sessoes = $caixaModel->listarSessoes(1);

        $mesas_abertas = 0;
        if ($sessao) {
            $db = Database::getInstance();
            $stmt = $db->prepare("SELECT COUNT(*) FROM comandas WHERE status IN ('aberta', 'aguardando_pagamento') AND mesa_id IS NOT NULL");
            $stmt->execute();
            $mesas_abertas = $stmt->fetchColumn();
        }

        require_once __DIR__ . '/../Views/caixa/index.php';
    }

    public function abrir()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $caixaModel = new Caixa();
            if (!$caixaModel->getSessaoAberta()) {
                $valor_cover = (float) str_replace(',', '.', $_POST['valor_cover']);
                $aplicar_taxa = isset($_POST['aplicar_taxa']);
                $caixaModel->abrir($_SESSION['usuario_id'], $valor_cover, $aplicar_taxa);
            }
        }
        header('Location: ' . BASE_URL . '/');
        exit;
    }

    public function fechar()
    {
        $db = Database::getInstance();

        // 1. Cancela comandas virtuais sem mesa (ex: cartões da balança esquecidos)
        $db->exec("UPDATE comandas SET status = 'cancelada', fechada_em = now() 
                   WHERE status IN ('aberta', 'aguardando_pagamento') AND mesa_id IS NULL");

        // 2. Verifica se ainda há mesas físicas com conta aberta
        $stmt = $db->prepare("SELECT COUNT(*) FROM comandas 
                              WHERE status IN ('aberta', 'aguardando_pagamento') 
                              AND mesa_id IS NOT NULL");
        $stmt->execute();
        $mesas_abertas = $stmt->fetchColumn();

        if ($mesas_abertas > 0) {
            header('Location: ' . BASE_URL . '/caixa?erro=mesas_abertas');
            exit;
        }

        $caixaModel = new Caixa();
        $sessao = $caixaModel->getSessaoAberta();

        if ($sessao) {
            $caixaModel->fechar($sessao['id'], $_SESSION['usuario_id']);
            header('Location: ' . BASE_URL . '/caixa/relatorio/' . $sessao['id']);
            exit;
        }

        header('Location: ' . BASE_URL . '/');
        exit;
    }

    public function reabrir($sessao_id)
    {
        // Apenas gerente e admin (admin tem passe livre no Auth::requireRole)
        \Core\Auth::requireRole(['gerente']);

        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            header('Location: ' . BASE_URL . '/caixa');
            exit;
        }

        $caixaModel = new Caixa();
        // Verifica se já existe outro caixa aberto para não ferir o índice único
        if ($caixaModel->getSessaoAberta()) {
            header('Location: ' . BASE_URL . '/caixa?erro=caixa_aberto');
            exit;
        }

        $caixaModel->reabrir($sessao_id);
        header('Location: ' . BASE_URL . '/caixa?msg=reaberto');
        exit;
    }

    public function relatorio($sessao_id)
    {
        $db = Database::getInstance();

        // 1. Pega os dados da sessão
        $stmt = $db->prepare("SELECT * FROM sessoes_caixa WHERE id = :id");
        $stmt->execute(['id' => $sessao_id]);
        $sessao = $stmt->fetch();

        if (!$sessao)
            die("Sessão de caixa não encontrada.");

        $caixaModel = new Caixa();
        $outro_caixa_aberto = ($sessao['status'] === 'fechado' && $caixaModel->getSessaoAberta() !== false);

        // Datas para o filtro
        $data_abertura = $sessao['data_abertura'];
        $data_fechamento = $sessao['data_fechamento'] ?? date('Y-m-d H:i:s');

        // 2. Resumo Financeiro de Comandas Fechadas neste período
        $stmtResumo = $db->prepare("
            SELECT 
                COUNT(id) as qtd_comandas,
                SUM(subtotal) as total_subtotal,
                SUM(desconto) as total_desconto,
                SUM(taxa_servico) as total_taxa,
                SUM(couvert_artistico) as total_cover,
                SUM(total) as total_geral
            FROM comandas
            WHERE estabelecimento_id = 1
              AND status = 'fechada'
              AND fechada_em >= :abertura
              AND fechada_em <= :fechamento
        ");
        $stmtResumo->execute(['abertura' => $data_abertura, 'fechamento' => $data_fechamento]);
        $resumo = $stmtResumo->fetch();

        // 3. Faturamento por Forma de Pagamento
        $stmtPag = $db->prepare("
            SELECT p.forma_pagamento, SUM(p.valor) as total
            FROM pagamentos p
            JOIN comandas c ON c.id = p.comanda_id
            WHERE p.status = 'confirmado'
              AND c.fechada_em >= :abertura
              AND c.fechada_em <= :fechamento
            GROUP BY p.forma_pagamento
        ");
        $stmtPag->execute(['abertura' => $data_abertura, 'fechamento' => $data_fechamento]);
        $pagamentos = $stmtPag->fetchAll(\PDO::FETCH_KEY_PAIR); // Retorna ['dinheiro' => 150.00, 'pix' => 200.00]

        // 4. Lista de Produtos Vendidos
        $stmtItens = $db->prepare("
            SELECT ci.nome_snapshot, SUM(ci.quantidade) as qtd, SUM(ci.total) as total
            FROM comanda_itens ci
            JOIN comandas c ON c.id = ci.comanda_id
            WHERE c.status = 'fechada'
              AND ci.status != 'cancelado'
              AND c.fechada_em >= :abertura
              AND c.fechada_em <= :fechamento
            GROUP BY ci.nome_snapshot
            ORDER BY qtd DESC
        ");
        $stmtItens->execute(['abertura' => $data_abertura, 'fechamento' => $data_fechamento]);
        $itens_vendidos = $stmtItens->fetchAll();

        // 5. Pagamentos detalhados em cartão (conferência de comprovantes)
        $stmtCartoes = $db->prepare("
            SELECT p.id, p.forma_pagamento, p.valor, p.autorizacao, p.criado_em,
                   c.numero AS comanda_numero, m.numero AS mesa_numero,
                   u.nome AS operador_nome
            FROM pagamentos p
            JOIN comandas c ON c.id = p.comanda_id
            LEFT JOIN mesas m ON m.id = c.mesa_id
            LEFT JOIN usuarios u ON u.id = p.registrado_por
            WHERE p.status = 'confirmado'
              AND p.forma_pagamento IN ('credito', 'debito')
              AND c.fechada_em >= :abertura
              AND c.fechada_em <= :fechamento
            ORDER BY p.criado_em ASC
        ");
        $stmtCartoes->execute(['abertura' => $data_abertura, 'fechamento' => $data_fechamento]);
        $pagamentos_cartao = $stmtCartoes->fetchAll();

        require_once __DIR__ . '/../Views/caixa/relatorio.php';
    }
}
