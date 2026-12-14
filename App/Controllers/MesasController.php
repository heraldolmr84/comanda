<?php

namespace App\Controllers;

use App\Models\Mesa;

class MesasController
{

    public function __construct()
    {
        \Core\Auth::requireRole(['gerente', 'caixa', 'garcom', 'cozinha']);
    }

    // Tela principal (Salão)
    public function index()
    {
        $mesaModel = new Mesa();
        $mesas = $mesaModel->listarTodas(1);

        // Verifica o caixa
        $caixaModel = new \App\Models\Caixa();
        $caixa_aberto = $caixaModel->getSessaoAberta() !== false;

        require_once __DIR__ . '/../Views/mesas/index.php';
    }

    // Tela de Gerenciamento (Admin)
    public function admin()
    {
        $mesaModel = new Mesa();
        $mesas = $mesaModel->listarTodas(1);
        require_once __DIR__ . '/../Views/mesas/admin.php';
    }

    // Salvar nova mesa
    public function salvar()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $numero = trim($_POST['numero']);
            $capacidade = !empty($_POST['capacidade']) ? (int) $_POST['capacidade'] : null;

            if (!empty($numero)) {
                $mesaModel = new Mesa();
                try {
                    $mesaModel->criar($numero, $capacidade);
                } catch (\Exception $e) {
                    // Tratar erro de número duplicado, se houver
                }
            }
        }
        header('Location: ' . BASE_URL . '/mesas/admin');
        exit;
    }

    // Excluir mesa
    public function excluir($id)
    {
        $mesaModel = new Mesa();
        $mesaModel->excluir($id);
        header('Location: ' . BASE_URL . '/mesas/admin');
        exit;
    }

    public function statusJson()
    {
        header('Content-Type: application/json; charset=utf-8');
        \Core\Auth::check();

        $mesaModel = new Mesa();
        $mesas = $mesaModel->listarTodas(1);

        $caixaModel = new \App\Models\Caixa();
        $caixa_aberto = $caixaModel->getSessaoAberta() !== false;

        $mesasFormatadas = [];
        foreach ($mesas as $m) {
            $mesasFormatadas[] = [
                'id' => (int) $m['id'],
                'numero' => $m['numero'],
                'capacidade' => $m['capacidade'],
                'status' => $m['status'],
                'comanda_aberta_id' => $m['comanda_aberta_id'] ? (int) $m['comanda_aberta_id'] : null,
                'total' => $m['total'] ? number_format((float) $m['total'], 2, ',', '.') : '0,00'
            ];
        }

        echo json_encode([
            'caixa_aberto' => $caixa_aberto,
            'mesas' => $mesasFormatadas
        ]);
    }
}
