<?php
/** 
 * @var array $kpis
 * @var array $por_forma
 * @var array $mais_vendidos
 * @var array $por_setor
 * @var array $aberto_agora
 * @var array $evolucao_7dias
 * @var string $data_inicio
 * @var string $data_fim
 */
$estabRel = ['nome' => 'Estabelecimento'];
if (class_exists('\App\Models\Estabelecimento')) {
    $estabRel = \App\Models\Estabelecimento::getAtual();
}
require_once __DIR__ . '/../layouts/header.php';
?>

<style>
    .container-90 { width: 90%; max-width: 90%; margin-left: auto; margin-right: auto; }
    @media print {
        .no-print { display: none !important; }
        body { background: #fff !important; }
        .card { box-shadow: none !important; border: 1px solid #ddd !important; }
    }
    .kpi-card { border-left: 5px solid #0d6efd; }
    .kpi-card.success { border-left-color: #198754; }
    .kpi-card.danger  { border-left-color: #dc3545; }
    .kpi-card.warning { border-left-color: #ffc107; }
</style>

<div class="container-90">

    <div class="d-flex justify-content-between align-items-center mb-4 no-print">
        <h2 class="fw-bold"><i class="bi bi-bar-chart-line-fill"></i> Dashboard Gerencial</h2>
        <div>
            <a href="<?= BASE_URL ?>/caixa" class="btn btn-outline-dark btn-sm me-2"><i class="bi bi-safe"></i> Controle de Caixa</a>
            <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary btn-sm"><i class="bi bi-arrow-left"></i> Voltar ao Salão</a>
        </div>
    </div>

    <div class="text-center mb-3">
        <h5 class="fw-bold mb-0"><?= htmlspecialchars($estabRel['nome'] ?? 'Estabelecimento') ?></h5>
        <small class="text-muted">Período: <?= date('d/m/Y', strtotime($data_inicio)) ?> a <?= date('d/m/Y', strtotime($data_fim)) ?></small>
    </div>

    <!-- Filtro -->
    <div class="card shadow-sm border-0 mb-4 no-print">
        <div class="card-body py-3">
            <form method="GET" action="<?= BASE_URL ?>/relatorios" class="row g-2 align-items-end">
                <div class="col-md-3">
                    <label class="form-label small fw-bold mb-1">Data Inicial</label>
                    <input type="date" name="data_inicio" class="form-control form-control-sm" value="<?= htmlspecialchars($data_inicio) ?>" required>
                </div>
                <div class="col-md-3">
                    <label class="form-label small fw-bold mb-1">Data Final</label>
                    <input type="date" name="data_fim" class="form-control form-control-sm" value="<?= htmlspecialchars($data_fim) ?>" required>
                </div>
                <div class="col-md-3">
                    <button type="submit" class="btn btn-primary btn-sm fw-bold w-100"><i class="bi bi-funnel"></i> Filtrar</button>
                </div>
                <div class="col-md-3 text-end">
                    <button type="button" onclick="window.print()" class="btn btn-outline-dark btn-sm w-100"><i class="bi bi-printer"></i> Imprimir</button>
                </div>
            </form>
        </div>
    </div>

    <!-- KPIs -->
    <div class="row g-3 mb-4">
        <div class="col-md-3">
            <div class="card shadow-sm border-0 kpi-card success h-100">
                <div class="card-body">
                    <div class="text-muted small text-uppercase fw-bold">Faturamento Fechado</div>
                    <h3 class="fw-bold text-success mt-1 mb-0">R$ <?= number_format((float)$kpis['total_geral'], 2, ',', '.') ?></h3>
                    <small class="text-muted"><?= (int)$kpis['qtd_comandas'] ?> comandas fechadas</small>
                </div>
            </div>
        </div>
        <div class="col-md-3">
            <div class="card shadow-sm border-0 kpi-card h-100">
                <div class="card-body">
                    <div class="text-muted small text-uppercase fw-bold">Ticket Médio</div>
                    <h3 class="fw-bold text-primary mt-1 mb-0">R$ <?= number_format((float)$kpis['ticket_medio'], 2, ',', '.') ?></h3>
                    <small class="text-muted">por comanda fechada</small>
                </div>
            </div>
        </div>
        <div class="col-md-3">
            <div class="card shadow-sm border-0 kpi-card warning h-100">
                <div class="card-body">
                    <div class="text-muted small text-uppercase fw-bold">Em Aberto Agora</div>
                    <h3 class="fw-bold text-warning text-dark mt-1 mb-0">R$ <?= number_format((float)$aberto_agora['valor_em_aberto'], 2, ',', '.') ?></h3>
                    <small class="text-muted"><?= (int)$aberto_agora['qtd_mesas_abertas'] ?> mesas ocupadas</small>
                </div>
            </div>
        </div>
        <div class="col-md-3">
            <div class="card shadow-sm border-0 kpi-card danger h-100">
                <div class="card-body">
                    <div class="text-muted small text-uppercase fw-bold">Descontos / Taxas / Cover</div>
                    <div class="small mt-1">
                        <span class="text-danger fw-bold">- R$ <?= number_format((float)$kpis['total_desconto'], 2, ',', '.') ?></span><br>
                        <span class="text-success">+ R$ <?= number_format((float)$kpis['total_taxa'] + (float)$kpis['total_cover'], 2, ',', '.') ?></span>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <!-- Gráficos -->
    <div class="row g-4 mb-4">
        <div class="col-md-4">
            <div class="card shadow-sm border-0 h-100">
                <div class="card-header bg-white fw-bold">Formas de Pagamento</div>
                <div class="card-body d-flex justify-content-center align-items-center" style="height: 260px;">
                    <canvas id="graficoFormaPagamento"></canvas>
                </div>
            </div>
        </div>
        <div class="col-md-4">
            <div class="card shadow-sm border-0 h-100">
                <div class="card-header bg-white fw-bold">Faturamento por Setor</div>
                <div class="card-body d-flex justify-content-center align-items-center" style="height: 260px;">
                    <canvas id="graficoSetor"></canvas>
                </div>
            </div>
        </div>
        <div class="col-md-4">
            <div class="card shadow-sm border-0 h-100">
                <div class="card-header bg-white fw-bold">Evolução (Últimos 7 dias)</div>
                <div class="card-body d-flex justify-content-center align-items-center" style="height: 260px;">
                    <canvas id="graficoEvolucao"></canvas>
                </div>
            </div>
        </div>
    </div>

    <!-- Tabelas -->
    <div class="row g-4 mb-4">
        <div class="col-md-7">
            <div class="card shadow-sm border-0">
                <div class="card-header bg-dark text-white fw-bold"><i class="bi bi-trophy"></i> Top Produtos Mais Vendidos</div>
                <div class="card-body p-0">
                    <table class="table table-hover table-sm mb-0">
                        <thead class="table-light">
                            <tr><th>#</th><th>Produto</th><th class="text-center">Qtd</th><th class="text-end">Faturamento</th></tr>
                        </thead>
                        <tbody>
                            <?php if (empty($mais_vendidos)): ?>
                                <tr><td colspan="4" class="text-center text-muted py-3">Nenhuma venda fechada neste período.</td></tr>
                            <?php endif; ?>
                            <?php foreach ($mais_vendidos as $idx => $prod): ?>
                                <tr>
                                    <td class="fw-bold"><?= $idx + 1 ?>º</td>
                                    <td><?= $prod['produto'] ?></td>
                                    <td class="text-center fw-bold"><?= (float)$prod['quantidade_total'] ?></td>
                                    <td class="text-end text-success fw-bold">R$ <?= number_format((float)$prod['faturamento_total'], 2, ',', '.') ?></td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
        <div class="col-md-5">
            <div class="card shadow-sm border-0">
                <div class="card-header bg-dark text-white fw-bold"><i class="bi bi-credit-card"></i> Recebimentos por Forma</div>
                <div class="card-body p-0">
                    <table class="table table-sm mb-0">
                        <thead class="table-light">
                            <tr><th>Forma</th><th class="text-end">Total</th></tr>
                        </thead>
                        <tbody>
                            <?php if (empty($por_forma)): ?>
                                <tr><td colspan="2" class="text-center text-muted py-3">Sem recebimentos no período.</td></tr>
                            <?php endif; ?>
                            <?php foreach ($por_forma as $f): ?>
                                <tr>
                                    <td class="text-uppercase fw-bold"><?= $f['forma_pagamento'] ?></td>
                                    <td class="text-end fw-bold text-success">R$ <?= number_format((float)$f['total'], 2, ',', '.') ?></td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    </div>

</div><!-- /container-90 -->

<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.0/dist/chart.umd.min.js"></script>
<script>
    const dadosForma = <?= json_encode(array_map(fn($f) => [
        'label' => ucfirst($f['forma_pagamento']),
        'valor' => (float)$f['total']
    ], $por_forma)) ?>;

    const dadosSetor = <?= json_encode(array_map(fn($s) => [
        'label' => ucfirst($s['setor']),
        'valor' => (float)$s['total']
    ], $por_setor)) ?>;

    const dadosEvolucao = <?= json_encode(array_map(fn($e) => [
        'label' => date('d/m', strtotime($e['dia'])),
        'valor' => (float)$e['total_dia']
    ], $evolucao_7dias)) ?>;

    const cores = ['#0d6efd', '#198754', '#ffc107', '#dc3545', '#6f42c1', '#20c997', '#fd7e14', '#6c757d'];

    if (dadosForma.length > 0) {
        new Chart(document.getElementById('graficoFormaPagamento'), {
            type: 'doughnut',
            data: { labels: dadosForma.map(d => d.label), datasets: [{ data: dadosForma.map(d => d.valor), backgroundColor: cores }] },
            options: { responsive: true, maintainAspectRatio: false }
        });
    }
    if (dadosSetor.length > 0) {
        new Chart(document.getElementById('graficoSetor'), {
            type: 'pie',
            data: { labels: dadosSetor.map(d => d.label), datasets: [{ data: dadosSetor.map(d => d.valor), backgroundColor: cores }] },
            options: { responsive: true, maintainAspectRatio: false }
        });
    }
    if (dadosEvolucao.length > 0) {
        new Chart(document.getElementById('graficoEvolucao'), {
            type: 'bar',
            data: { labels: dadosEvolucao.map(d => d.label), datasets: [{ label: 'Faturamento (R$)', data: dadosEvolucao.map(d => d.valor), backgroundColor: '#198754' }] },
            options: { responsive: true, maintainAspectRatio: false, scales: { y: { beginAtZero: true } }, plugins: { legend: { display: false } } }
        });
    }
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>