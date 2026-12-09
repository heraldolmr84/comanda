<?php require_once __DIR__ . '/../layouts/header.php'; ?>
<div class="row justify-content-center mt-5">
    <div class="col-md-6 col-lg-5">
        <div class="card shadow border-0">
            <div class="card-header bg-dark text-white text-center py-3">
                <h4 class="mb-0"><i class="bi bi-safe"></i> Abertura de Caixa</h4>
                <small>Defina as regras para o dia de hoje</small>
            </div>
            <div class="card-body p-4">
                <?php if (isset($caixa_aberto_hoje) && $caixa_aberto_hoje): ?>
                    <div class="alert alert-success text-center">
                        <i class="bi bi-check-circle-fill"></i> O caixa já foi aberto hoje às <?= $dados['hora_abertura'] ?>.<br>
                        Cover atual: R$ <?= number_format($dados['valor_cover'], 2, ',', '.') ?><br>
                        Taxa de 10%: <?= $dados['aplicar_taxa'] ? 'Ativada' : 'Desativada' ?>
                    </div>
                    <a href="<?= BASE_URL ?>/" class="btn btn-primary w-100">Ir para o Salão</a>
                    <a href="<?= BASE_URL ?>/caixa/abrir" class="btn btn-outline-secondary w-100 mt-2">Reabrir / Alterar</a>
                <?php else: ?>
                    <form action="<?= BASE_URL ?>/caixa/salvarAbertura" method="POST">
                        <div class="mb-3">
                            <label class="form-label fw-bold">Valor do Cover Artístico (R$)</label>
                            <input type="text" name="valor_cover" class="form-control form-control-lg" placeholder="Ex: 10.00" value="0.00" required>
                            <small class="text-muted">Deixe 0.00 se hoje não houver cover.</small>
                        </div>
                        <div class="form-check form-switch mb-4">
                            <input class="form-check-input" type="checkbox" name="aplicar_taxa" id="aplicar_taxa" checked>
                            <label class="form-check-label fw-bold" for="aplicar_taxa">Cobrar Taxa de Serviço (10%)</label>
                        </div>
                        <button type="submit" class="btn btn-success btn-lg w-100 fw-bold">
                            <i class="bi bi-unlock-fill"></i> Abrir Caixa e Iniciar o Dia
                        </button>
                    </form>
                <?php endif; ?>
            </div>
        </div>
    </div>
</div>
<?php require_once __DIR__ . '/../layouts/footer.php'; ?>