<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="d-flex justify-content-between align-items-center mb-4">
    <h2 class="fw-bold"><i class="bi bi-gear-fill"></i> Gerenciar Mesas</h2>
    <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary">Voltar ao Salão</a>
</div>

<div class="row">
    <!-- Formulário de Cadastro -->
    <div class="col-md-4">
        <div class="card shadow-sm border-0">
            <div class="card-header bg-dark text-white fw-bold">Nova Mesa</div>
            <div class="card-body">
                <form action="<?= BASE_URL ?>/mesas/salvar" method="POST">
                    <div class="mb-3">
                        <label class="form-label">Número/Identificação</label>
                        <input type="text" name="numero" class="form-control" placeholder="Ex: 1, 2, VIP" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Capacidade (opcional)</label>
                        <input type="number" name="capacidade" class="form-control" placeholder="Ex: 4">
                    </div>
                    <button type="submit" class="btn btn-success w-100 fw-bold">Cadastrar Mesa</button>
                </form>
            </div>
        </div>
    </div>

    <!-- Tabela de Mesas -->
    <div class="col-md-8">
        <div class="card shadow-sm border-0">
            <div class="card-body p-0">
                <table class="table table-hover mb-0">
                    <thead class="table-light">
                        <tr>
                            <th>Número</th>
                            <th>Capacidade</th>
                            <th>Status Atual</th>
                            <th class="text-end">Ações</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($mesas as $mesa): ?>
                            <tr>
                                <td class="fw-bold"><?= $mesa['numero'] ?></td>
                                <td><?= $mesa['capacidade'] ? $mesa['capacidade'] . ' pessoas' : '-' ?></td>
                                <td>
                                    <span class="badge bg-<?= $mesa['status'] === 'livre' ? 'success' : 'danger' ?>">
                                        <?= ucfirst($mesa['status']) ?>
                                    </span>
                                </td>
                                <td class="text-end">
                                    <?php if ($mesa['status'] === 'livre'): ?>
                                        <a href="<?= BASE_URL ?>/mesas/excluir/<?= $mesa['id'] ?>"
                                            class="btn btn-sm btn-outline-danger"
                                            onclick="return confirm('Tem certeza que deseja excluir a Mesa <?= $mesa['numero'] ?>?');">
                                            Excluir
                                        </a>
                                    <?php else: ?>
                                        <button class="btn btn-sm btn-outline-secondary" disabled
                                            title="Mesa ocupada">Excluir</button>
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