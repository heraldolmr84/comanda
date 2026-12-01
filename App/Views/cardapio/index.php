<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="d-flex justify-content-between align-items-center mb-4">
    <h2 class="fw-bold">Gerenciar Cardápio</h2>
    <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary">Voltar ao Salão</a>
</div>

<!-- Abas do Bootstrap -->
<ul class="nav nav-tabs mb-4" id="myTab" role="tablist">
    <li class="nav-item" role="presentation">
        <button class="nav-link active fw-bold" id="produtos-tab" data-bs-toggle="tab" data-bs-target="#produtos"
            type="button" role="tab"><i class="bi bi-cup-hot"></i> Produtos</button>
    </li>
    <li class="nav-item" role="presentation">
        <button class="nav-link fw-bold" id="categorias-tab" data-bs-toggle="tab" data-bs-target="#categorias"
            type="button" role="tab"><i class="bi bi-tags"></i> Categorias</button>
    </li>
</ul>

<div class="tab-content" id="myTabContent">

    <!-- ABA DE PRODUTOS -->
    <div class="tab-pane fade show active" id="produtos" role="tabpanel">
        <div class="row">
            <div class="col-md-4">
                <div class="card shadow-sm border-0">
                    <div class="card-header bg-dark text-white fw-bold">Novo Produto</div>
                    <div class="card-body">
                        <form action="<?= BASE_URL ?>/cardapio/salvarProduto" method="POST">
                            <div class="mb-3">
                                <label class="form-label">Categoria</label>
                                <select name="categoria_id" class="form-select" required>
                                    <option value="">Selecione...</option>
                                    <?php foreach ($categorias as $cat): ?>
                                        <option value="<?= $cat['id'] ?>">
                                            <?= $cat['nome'] ?>
                                        </option>
                                    <?php endforeach; ?>
                                </select>
                            </div>
                            <div class="mb-3">
                                <label class="form-label">Nome do Produto</label>
                                <input type="text" name="nome" class="form-control" required>
                            </div>
                            <div class="mb-3">
                                <label class="form-label">Preço (R$)</label>
                                <input type="text" name="preco" class="form-control" placeholder="Ex: 15.90" required>
                            </div>
                            <button type="submit" class="btn btn-success w-100 fw-bold">Cadastrar Produto</button>
                        </form>
                    </div>
                </div>
            </div>

            <div class="col-md-8">
                <div class="card shadow-sm border-0">
                    <div class="card-body p-0">
                        <table class="table table-hover mb-0">
                            <thead class="table-light">
                                <tr>
                                    <th>Produto</th>
                                    <th>Categoria</th>
                                    <th>Preço</th>
                                    <th>Status</th>
                                    <th class="text-end">Ações</th>
                                </tr>
                            </thead>
                            <tbody>
                                <?php foreach ($produtos as $p): ?>
                                    <tr>
                                        <td class="fw-bold">
                                            <?= $p['nome'] ?>
                                        </td>
                                        <td>
                                            <?= $p['categoria_nome'] ?>
                                        </td>
                                        <td class="text-success fw-bold">R$
                                            <?= number_format($p['preco'], 2, ',', '.') ?>
                                        </td>
                                        <td>
                                            <a href="<?= BASE_URL ?>/cardapio/statusProduto/<?= $p['id'] ?>"
                                                class="text-decoration-none">
                                                <span
                                                    class="badge bg-<?= $p['disponivel'] ? 'success' : 'warning text-dark' ?>">
                                                    <?= $p['disponivel'] ? 'Disponível' : 'Esgotado' ?>
                                                </span>
                                            </a>
                                        </td>
                                        <td class="text-end">
                                            <a href="<?= BASE_URL ?>/cardapio/excluirProduto/<?= $p['id'] ?>"
                                                class="btn btn-sm btn-outline-danger"
                                                onclick="return confirm('Excluir este produto?');">Excluir</a>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <!-- ABA DE CATEGORIAS -->
    <div class="tab-pane fade" id="categorias" role="tabpanel">
        <div class="row">
            <div class="col-md-4">
                <div class="card shadow-sm border-0">
                    <div class="card-header bg-dark text-white fw-bold">Nova Categoria</div>
                    <div class="card-body">
                        <form action="<?= BASE_URL ?>/cardapio/salvarCategoria" method="POST">
                            <div class="mb-3">
                                <label class="form-label">Nome da Categoria</label>
                                <input type="text" name="nome" class="form-control" required>
                            </div>
                            <button type="submit" class="btn btn-primary w-100 fw-bold">Cadastrar Categoria</button>
                        </form>
                    </div>
                </div>
            </div>

            <div class="col-md-8">
                <div class="card shadow-sm border-0">
                    <div class="card-body p-0">
                        <table class="table table-hover mb-0">
                            <thead class="table-light">
                                <tr>
                                    <th>Nome da Categoria</th>
                                    <th class="text-end">Ações</th>
                                </tr>
                            </thead>
                            <tbody>
                                <?php foreach ($categorias as $c): ?>
                                    <tr>
                                        <td class="fw-bold">
                                            <?= $c['nome'] ?>
                                        </td>
                                        <td class="text-end">
                                            <a href="<?= BASE_URL ?>/cardapio/excluirCategoria/<?= $c['id'] ?>"
                                                class="btn btn-sm btn-outline-danger"
                                                onclick="return confirm('Excluir categoria? Todos os produtos dela ficarão ocultos.');">Excluir</a>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </div>
    </div>

</div>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>