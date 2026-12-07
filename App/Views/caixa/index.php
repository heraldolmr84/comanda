<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="row justify-content-center mt-5">
    <div class="col-md-6 col-lg-5">
        <div class="card shadow border-0">
            <div class="card-header bg-dark text-white text-center py-3">
                <h4 class="mb-0"><i class="bi bi-safe"></i> Controle de Caixa</h4>
            </div>

            <?php if ($sessao): ?>

                <!-- CAIXA ABERTO -->
                <div class="card-body p-4 text-center">

                    <!-- ALERTA DE ERRO SE TENTAR FECHAR COM MESAS ABERTAS -->
                    <?php if (isset($_GET['erro']) && $_GET['erro'] === 'mesas_abertas'): ?>
                        <div class="alert alert-danger fw-bold">
                            <i class="bi bi-x-octagon-fill"></i> ERRO: Feche e pague todas as mesas antes de fechar o caixa!
                        </div>
                    <?php endif; ?>

                    <div class="alert alert-success mb-4">
                        <h5 class="fw-bold mb-1"><i class="bi bi-check-circle-fill"></i> Caixa Aberto</h5>
                        <p class="mb-0">Aberto por: <strong><?= $_SESSION['usuario_nome'] ?></strong></p>
                    </div>

                    <div class="row text-start mb-4">
                        <div class="col-6">Cover do Dia:</div>
                        <div class="col-6 text-end fw-bold">R$ <?= number_format($sessao['valor_cover'], 2, ',', '.') ?>
                        </div>
                        <div class="col-6">Taxa de Serviço:</div>
                        <div class="col-6 text-end fw-bold"><?= $sessao['aplicar_taxa'] ? '10% Ativada' : 'Desativada' ?>
                        </div>
                    </div>

                    <?php if ($mesas_abertas > 0): ?>
                        <div class="alert alert-warning text-start small">
                            <i class="bi bi-exclamation-triangle-fill"></i> Atenção: Existem <strong><?= $mesas_abertas ?> mesas
                                abertas</strong>. Feche todas as contas antes de fechar o caixa.
                        </div>
                    <?php endif; ?>

                    <form action="<?= BASE_URL ?>/caixa/fechar" method="POST"
                        onsubmit="return confirm('Tem certeza que deseja FECHAR o caixa?');">
                        <button type="submit" class="btn btn-danger btn-lg w-100 fw-bold" <?= $mesas_abertas > 0 ? 'disabled' : '' ?>>
                            <i class="bi bi-lock-fill"></i> Fechar Caixa e Encerrar o Dia
                        </button>
                    </form>
                </div>
            <?php else: ?>
                <!-- CAIXA FECHADO -->
                <div class="card-body p-4">
                    <div class="alert alert-danger text-center">
                        <i class="bi bi-x-circle-fill"></i> O caixa está fechado. Nenhuma mesa pode ser aberta.
                    </div>
                    <form action="<?= BASE_URL ?>/caixa/abrir" method="POST">
                        <div class="mb-3">
                            <label class="form-label fw-bold">Valor do Cover (R$)</label>
                            <input type="text" name="valor_cover" class="form-control form-control-lg" value="0.00"
                                required>
                        </div>
                        <div class="form-check form-switch mb-4">
                            <input class="form-check-input" type="checkbox" name="aplicar_taxa" id="aplicar_taxa" checked>
                            <label class="form-check-label fw-bold" for="aplicar_taxa">Aplicar Taxa de Serviço (10%)</label>
                        </div>
                        <button type="submit" class="btn btn-success btn-lg w-100 fw-bold">
                            <i class="bi bi-unlock-fill"></i> Abrir Caixa e Iniciar Dia
                        </button>
                    </form>
                </div>
            <?php endif; ?>
        </div>
    </div>
</div>
<?php require_once __DIR__ . '/../layouts/footer.php'; ?>