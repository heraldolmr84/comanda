<?php
require_once __DIR__ . '/../../../Core/Auth.php';
\Core\Auth::check(); // Bloqueia quem não está logado
require_once __DIR__ . '/../layouts/header.php';
?>

<div class="container">

    <?php if (!$caixa_aberto): ?>
        <div class="alert alert-danger d-flex justify-content-between align-items-center shadow-sm">
            <span class="fs-5"><i class="bi bi-exclamation-octagon-fill"></i> O CAIXA ESTÁ FECHADO. As mesas não podem ser
                abertas.</span>
            <a href="<?= BASE_URL ?>/caixa" class="btn btn-dark fw-bold">Abrir Caixa Agora</a>
        </div>
    <?php endif; ?>

    <div class="d-flex justify-content-between align-items-center mb-4 mt-2">
        <h2 class="fw-bold">Salão - Mesas</h2>
        <div>
            <!-- Botões restritos a Gerente/Admin -->
            <?php if (in_array($_SESSION['usuario_perfil'], ['admin', 'gerente'])): ?>
                <a href="<?= BASE_URL ?>/mesas/admin" class="btn btn-dark btn-sm me-2"><i class="bi bi-grid-3x3-gap"></i> Mesas</a>
                <a href="<?= BASE_URL ?>/usuarios" class="btn btn-dark btn-sm me-2"><i class="bi bi-people"></i> Equipe</a>
                <a href="<?= BASE_URL ?>/cardapio" class="btn btn-dark btn-sm me-2"><i class="bi bi-journal-text"></i> Cardápio</a>
            <?php endif; ?>

            <!-- Botão do Caixa (Gerente e Caixa) -->
            <?php if (in_array($_SESSION['usuario_perfil'], ['admin', 'gerente', 'caixa'])): ?>
                <a href="<?= BASE_URL ?>/caixa" class="btn btn-<?= $caixa_aberto ? 'danger' : 'success' ?> btn-sm fw-bold me-2">
                    <i class="bi bi-safe"></i> <?= $caixa_aberto ? 'Fechar Caixa' : 'Abrir Caixa' ?>
                </a>
            <?php endif; ?>

            <!-- Botões liberados para todos (Garçom, Cozinha, etc) -->
            <a href="<?= BASE_URL ?>/balanca" class="btn btn-primary btn-sm me-2" target="_blank"><i class="bi bi-speedometer2"></i> Balança</a>
            <a href="<?= BASE_URL ?>/cozinha" class="btn btn-danger btn-sm me-3" target="_blank"><i class="bi bi-fire"></i> Cozinha</a>

            <span class="badge bg-success">Livre</span>
            <span class="badge bg-danger">Ocupada</span>
        </div>
    </div>

    <div class="row g-4">
        <?php foreach ($mesas as $mesa): ?>
            <?php
            // Define a cor e o texto baseado no status da mesa
            $status = $mesa['status'];
            $bgClass = 'livre';
            $borderClass = 'border-success';
            $textClass = 'text-success';
            $statusTexto = 'Livre';

            if ($status === 'ocupada') {
                $bgClass = 'ocupada';
                $borderClass = 'border-danger';
                $textClass = 'text-danger';
                $statusTexto = 'Ocupada';
            } elseif ($status === 'reservada') {
                $bgClass = 'reservada';
                $borderClass = 'border-warning';
                $textClass = 'text-warning text-dark';
                $statusTexto = 'Reservada';
            }
            ?>
            <div class="col-6 col-md-4 col-lg-3">
                <!-- Card da Mesa -->
                <div class="card shadow-sm h-100 mesa-card <?= $borderClass ?> <?= $bgClass ?>"
                    onclick="abrirComanda(<?= $mesa['id'] ?>, '<?= $mesa['numero'] ?>', <?= $mesa['comanda_aberta_id'] ? 'true' : 'false' ?>, '<?= $status ?>')"
                    style="cursor: pointer; transition: transform 0.2s; position: relative;">

                    <!-- Botão de Reserva (Fica no canto superior direito) -->
                    <?php if ($status !== 'ocupada'): ?>
                        <button class="btn btn-sm btn-light shadow-sm"
                            style="position: absolute; top: 10px; right: 10px; z-index: 10;"
                            title="<?= $status === 'reservada' ? 'Cancelar Reserva' : 'Reservar Mesa' ?>"
                            onclick="alternarReserva(<?= $mesa['id'] ?>, event)">
                            <i
                                class="bi <?= $status === 'reservada' ? 'bi-x-circle text-danger' : 'bi-calendar-check text-warning' ?>"></i>
                        </button>
                    <?php endif; ?>

                    <div class="card-body text-center p-4">
                        <h1 class="display-4 fw-bold"><?= $mesa['numero'] ?></h1>
                        <p class="text-muted mb-2"><i class="bi bi-people-fill"></i> <?= $mesa['capacidade'] ?> lugares</p>

                        <?php if ($mesa['comanda_aberta_id']): ?>
                            <h5 class="text-danger fw-bold mt-3">R$ <?= number_format($mesa['total'], 2, ',', '.') ?></h5>
                        <?php else: ?>
                            <h5 class="<?= $textClass ?> fw-bold mt-3"><?= $statusTexto ?></h5>
                        <?php endif; ?>

                        <small class="<?= $status === 'ocupada' ? 'text-danger' : 'text-muted' ?>">
                            <?= $status === 'livre' ? 'Clique para abrir' : ($status === 'reservada' ? 'Aguardando clientes' : 'Clique para gerenciar') ?>
                        </small>
                    </div>
                </div>
            </div>
        <?php endforeach; ?>
    </div>
</div>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>