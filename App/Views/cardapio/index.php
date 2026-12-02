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
                            <div class="mb-2">
                                <label class="form-label">Categoria</label>
                                <select name="categoria_id" class="form-select form-select-sm" required>
                                    <option value="">Selecione...</option>
                                    <?php foreach ($categorias as $cat): ?>
                                        <option value="<?= $cat['id'] ?>">
                                            <?= $cat['nome'] ?>
                                        </option>
                                    <?php endforeach; ?>
                                </select>
                            </div>
                            <div class="mb-2">
                                <label class="form-label">Nome</label>
                                <input type="text" name="nome" class="form-control form-control-sm" required>
                            </div>
                            <div class="mb-2">
                                <label class="form-label">Preço Base (R$)</label>
                                <input type="text" name="preco" class="form-control form-control-sm"
                                    placeholder="Ex: 15.90" required>
                            </div>
                            <div class="mb-2">
                                <label class="form-label">URL da Imagem (Opcional)</label>
                                <input type="url" name="imagem_url" class="form-control form-control-sm"
                                    placeholder="https://...">
                            </div>
                            <div class="row mb-2">
                                <div class="col-6">
                                    <label class="form-label">Tempo Prep. (min)</label>
                                    <input type="number" name="tempo_preparo_min" class="form-control form-control-sm"
                                        placeholder="Ex: 15">
                                </div>

                                <!-- A DIV ESTOQUE COMEÇA AQUI OCULTA E FICA NA COLUNA DA DIREITA -->
                                <div class="col-6" id="div-estoque" style="display: none;">
                                    <label class="form-label text-primary fw-bold">Estoque Inicial</label>
                                    <input type="number" step="1" name="estoque_atual" id="input-estoque"
                                        class="form-control form-control-sm" placeholder="Ex: 20" disabled>
                                </div>
                            </div>

                            <div class="form-check form-switch mb-2 mt-3">
                                <input class="form-check-input" type="checkbox" name="controla_estoque" id="chk-estoque"
                                    onchange="toggleEstoque()">
                                <label class="form-check-label small fw-bold" for="chk-estoque">Controlar
                                    Estoque</label>
                            </div>
                            <div class="mb-2 p-2 bg-light border rounded" id="div-estoque" style="display: none;">
                                <label class="form-label text-primary fw-bold mb-1">Estoque Inicial</label>
                                <input type="number" step="1" name="estoque_atual" id="input-estoque"
                                    class="form-control form-control-sm" placeholder="Ex: 20" disabled>
                            </div>
                            <div class="form-check form-switch mb-1">
                                <input class="form-check-input" type="checkbox" name="vende_por_peso" id="chk-peso">
                                <label class="form-check-label small" for="chk-peso">Vende por Peso (KG)</label>
                            </div>
                            <div class="form-check form-switch mb-3">
                                <input class="form-check-input" type="checkbox" name="destaque" id="chk-destaque">
                                <label class="form-check-label small" for="chk-destaque">Destaque no Cardápio</label>
                            </div>

                            <button type="submit" class="btn btn-success btn-sm w-100 fw-bold">Cadastrar
                                Produto</button>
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
                                            <button class="btn btn-sm btn-outline-primary" data-bs-toggle="modal"
                                                data-bs-target="#modalVariacao<?= $p['id'] ?>">Variações</button>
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

<?php foreach ($produtos as $p): ?>
    <div class="modal fade" id="modalVariacao<?= $p['id'] ?>" tabindex="-1">
        <div class="modal-dialog">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title">Variações:
                        <?= $p['nome'] ?>
                    </h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
                </div>
                <div class="modal-body">
                    <form action="<?= BASE_URL ?>/cardapio/salvarVariacao" method="POST">
                        <input type="hidden" name="produto_id" value="<?= $p['id'] ?>">
                        <div class="row">
                            <div class="col-6"><input type="text" name="nome" class="form-control form-control-sm"
                                    placeholder="Ex: 600ml" required></div>
                            <div class="col-4"><input type="text" name="preco" class="form-control form-control-sm"
                                    placeholder="Ex: 14.90" required></div>
                            <div class="col-2"><button type="submit" class="btn btn-primary btn-sm w-100">+</button></div>
                        </div>
                    </form>
                    <hr>
                    <!-- Aqui você listaria as variações existentes chamando $prodModel->listarVariacoes($p['id']) -->
                </div>
            </div>
        </div>
    </div>
<?php endforeach; ?>

<script>
    function toggleEstoque() {
        const chkEstoque = document.getElementById('chk-estoque');
        const chkPeso = document.getElementById('chk-peso');
        const divEstoque = document.getElementById('div-estoque');
        const inputEstoque = document.getElementById('input-estoque');

        if (chkEstoque.checked) {
            divEstoque.style.display = 'block';
            inputEstoque.disabled = false;
            chkPeso.checked = false; // Desmarca o peso
        } else {
            divEstoque.style.display = 'none';
            inputEstoque.disabled = true;
            inputEstoque.value = '';
        }
    }

    function togglePeso() {
        const chkPeso = document.getElementById('chk-peso');
        const chkEstoque = document.getElementById('chk-estoque');

        if (chkPeso.checked) {
            chkEstoque.checked = false; // Desmarca o estoque
            toggleEstoque();
        }
    }
</script>


<?php require_once __DIR__ . '/../layouts/footer.php'; ?>