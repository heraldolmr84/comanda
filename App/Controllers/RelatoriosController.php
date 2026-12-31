<?php
namespace App\Controllers;

use App\Models\Relatorio;
use Core\Auth;

class RelatoriosController {

    public function __construct() {
        Auth::requireRole(['gerente']);
    }

    public function index() {
        $relModel = new Relatorio();

        $data_inicio = $_GET['data_inicio'] ?? date('Y-m-d');
        $data_fim    = $_GET['data_fim'] ?? date('Y-m-d');

        $inicio = $data_inicio . ' 00:00:00';
        $fim    = $data_fim . ' 23:59:59';

        $kpis           = $relModel->obterKpis($inicio, $fim);
        $por_forma      = $relModel->faturamentoPorForma($inicio, $fim);
        $mais_vendidos  = $relModel->produtosMaisVendidos($inicio, $fim);
        $por_setor      = $relModel->faturamentoPorSetor($inicio, $fim);
        $aberto_agora   = $relModel->panoramaAbertoAgora();
        $evolucao_7dias = $relModel->evolucaoUltimos7Dias();

        require_once __DIR__ . '/../Views/relatorios/index.php';
    }
}