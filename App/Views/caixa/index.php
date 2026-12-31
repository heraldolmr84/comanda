<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="row justify-content-center">
    <div class="col-md-8 col-lg-7">

        <?php if (isset($_GET['msg']) && $_GET['msg'] === 'reaberto'): ?>
            <div class="alert alert-success alert-dismissible fade show">
                <i class="bi bi-check-circle-fill"></i> Caixa reaberto para ajustes! Você já pode operar normalmente.
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        <?php endif; ?>

        <?php if (isset($_GET['erro']) && $_GET['erro'] === 'caixa_aberto'): ?>
            <div class="alert alert-danger alert-dismissible fade show">
                <i class="bi bi-x-octagon-fill"></i> Não é possível reabrir outro caixa enquanto já existe um caixa aberto no momento.
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        <?php endif; ?>

        <div class="card shadow border-0 mb-4">
            <div class="card-header bg-dark text-white text-center py-3">
                <h4 class="mb-0 fw-bold"><i class="bi bi-safe-fill"></i> Controle de Caixa</h4>
            </div>
            
            <?php if ($sessao): ?>
                <div class="card-body p-4 text-center">
                    <div class="alert alert-success mb-4">
                        <h5 class="fw-bold mb-1"><i class="bi bi-check-circle-fill"></i> Caixa Aberto (Sessão #<?= $sessao['id'] ?>)</h5>
                        <p class="mb-0">Aberto em: <?= date('d/m/Y H:i', strtotime($sessao['data_abertura'])) ?></p>
                    </div>
                    
                    <div class="row text-start mb-4 px-3">
                        <div class="col-6">Cover do Dia:</div>
                        <div class="col-6 text-end fw-bold">R$ <?= number_format($sessao['valor_cover'], 2, ',', '.') ?></div>
                        <div class="col-6">Taxa de Serviço:</div>
                        <div class="col-6 text-end fw-bold"><?= $sessao['aplicar_taxa'] ? '10% Ativada' : 'Desativada' ?></div>
                    </div>

                    <?php if ($mesas_abertas > 0): ?>
                        <div class="alert alert-warning text-start small">
                            <i class="bi bi-exclamation-triangle-fill"></i> Atenção: Existem <strong><?= $mesas_abertas ?> mesas abertas</strong>. Feche todas as contas antes de fechar o caixa.
                        </div>
                    <?php endif; ?>

                    <form action="<?= BASE_URL ?>/caixa/fechar" method="POST" onsubmit="return confirm('Tem certeza que deseja FECHAR o caixa?');">
                        <button type="submit" class="btn btn-danger btn-lg w-100 fw-bold" <?= $mesas_abertas > 0 ? 'disabled' : '' ?>>
                            <i class="bi bi-lock-fill"></i> Fechar Caixa e Encerrar o Dia
                        </button>
                    </form>
                </div>
            <?php else: ?>
                <div class="card-body p-4">
                    <div class="alert alert-danger text-center">
                        <i class="bi bi-x-circle-fill"></i> O caixa está fechado. Nenhuma mesa pode ser aberta.
                    </div>
                    <form action="<?= BASE_URL ?>/caixa/abrir" method="POST">
                        <div class="mb-3">
                            <label class="form-label fw-bold">Valor do Cover (R$)</label>
                            <input type="text" name="valor_cover" class="form-control form-control-lg" value="0.00" required>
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

        <!-- HISTÓRICO DE CAIXAS -->
        <div class="card shadow border-0 mb-4">
            <div class="card-header bg-secondary text-white fw-bold">
                <i class="bi bi-clock-history"></i> Histórico de Caixas (Sessões)
            </div>
            <div class="card-body p-0" style="max-height: 50vh; overflow-y: auto;">
                <table class="table table-hover table-sm mb-0 align-middle">
                    <thead class="table-light sticky-top">
                        <tr>
                            <th>#</th>
                            <th>Abertura</th>
                            <th>Fechamento</th>
                            <th>Operador</th>
                            <th>Status</th>
                            <th class="text-end">Ações</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($sessoes)): ?>
                            <tr><td colspan="6" class="text-center text-muted py-3">Nenhuma sessão registrada.</td></tr>
                        <?php endif; ?>
                        <?php foreach ($sessoes as $s): ?>
                            <tr>
                                <td class="fw-bold">#<?= $s['id'] ?></td>
                                <td><?= date('d/m/Y H:i', strtotime($s['data_abertura'])) ?></td>
                                <td>
                                    <?= $s['data_fechamento'] ? date('d/m/Y H:i', strtotime($s['data_fechamento'])) : '<span class="text-success">Em aberto</span>' ?>
                                </td>
                                <td>
                                    <small>Aber: <?= $s['usuario_abertura_nome'] ?? '?' ?></small>
                                    <?php if ($s['usuario_fechamento_nome']): ?>
                                        <br><small>Fech: <?= $s['usuario_fechamento_nome'] ?></small>
                                    <?php endif; ?>
                                </td>
                                <td>
                                    <span class="badge bg-<?= $s['status'] === 'aberto' ? 'success' : 'secondary' ?>">
                                        <?= ucfirst($s['status']) ?>
                                    </span>
                                </td>
                                <td class="text-end">
                                    <a href="<?= BASE_URL ?>/caixa/relatorio/<?= $s['id'] ?>" class="btn btn-sm btn-outline-primary" title="Ver Relatório">
                                        <i class="bi bi-file-earmark-bar-graph"></i> Relatório
                                    </a>
                                    <?php if ($s['status'] === 'fechado' && !$sessao && in_array($_SESSION['usuario_perfil'], ['admin', 'gerente'])): ?>
                                        <form action="<?= BASE_URL ?>/caixa/reabrir/<?= $s['id'] ?>" method="POST" class="d-inline" onsubmit="return confirm('Deseja REABRIR a sessão #<?= $s['id'] ?> para ajustes?');">
                                            <button type="submit" class="btn btn-sm btn-outline-warning" title="Reabrir Caixa">
                                                <i class="bi bi-arrow-counterclockwise"></i> Reabrir
                                            </button>
                                        </form>
                                    <?php endif; ?>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        </div>

    </div>
</div>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>