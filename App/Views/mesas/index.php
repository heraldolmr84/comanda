<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="container">
    <div class="d-flex justify-content-between align-items-center mb-4">
        <h2 class="fw-bold">Salão - Mesas</h2>
        <div>
            <a href="<?= BASE_URL ?>/mesas/admin" class="btn btn-dark btn-sm me-2"><i class="bi bi-gear"></i> Gerenciar
                Mesas</a>
            <a href="<?= BASE_URL ?>/usuarios" class="btn btn-dark btn-sm me-3"><i class="bi bi-people"></i> Equipe</a>
            <a href="<?= BASE_URL ?>/cardapio" class="btn btn-dark btn-sm me-3"><i class="bi bi-journal-text"></i>
                Cardápio</a>
            <span class="badge bg-success">Livre</span>
            <span class="badge bg-danger">Ocupada</span>
        </div>
    </div>

    <div class="row g-4">
        <?php foreach ($mesas as $mesa): ?>
            <div class="col-6 col-md-4 col-lg-3">
                <div class="card shadow-sm h-100 mesa-card <?= $mesa['comanda_aberta_id'] ? 'border-danger ocupada' : 'border-success livre' ?>"
                    onclick="abrirComanda(<?= $mesa['id'] ?>, '<?= $mesa['numero'] ?>', <?= $mesa['comanda_aberta_id'] ? 'true' : 'false' ?>)"
                    style="cursor: pointer; transition: transform 0.2s;">

                    <div class="card-body text-center p-4">
                        <h1 class="display-4 fw-bold">
                            <?= $mesa['numero'] ?>
                        </h1>
                        <p class="text-muted mb-2"><i class="bi bi-people-fill"></i>
                            <?= $mesa['capacidade'] ?> lugares
                        </p>

                        <?php if ($mesa['comanda_aberta_id']): ?>
                            <h5 class="text-danger fw-bold mt-3">R$
                                <?= number_format($mesa['total'], 2, ',', '.') ?>
                            </h5>
                            <small class="text-danger">Ocupada</small>
                        <?php else: ?>
                            <h5 class="text-success fw-bold mt-3">Livre</h5>
                            <small class="text-success">Clique para abrir</small>
                        <?php endif; ?>
                    </div>
                </div>
            </div>
        <?php endforeach; ?>
    </div>
</div>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>