<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="container-fluid px-4">
    <div class="d-flex justify-content-between align-items-center mb-4">
        <h2 class="fw-bold"><i class="bi bi-journal-text"></i> Gerenciar Cardápio</h2>
        <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary">Voltar ao Salão</a>
    </div>

    <!-- Abas do Bootstrap -->
    <ul class="nav nav-tabs mb-4" id="myTab" role="tablist">
        <li class="nav-item" role="presentation">
            <button class="nav-link active fw-bold" id="produtos-tab" data-bs-toggle="tab" data-bs-target="#produtos"
                type="button" role="tab">
                <i class="bi bi-cup-hot"></i> Produtos
            </button>
        </li>
        <li class="nav-item" role="presentation">
            <button class="nav-link fw-bold" id="categorias-tab" data-bs-toggle="tab" data-bs-target="#categorias"
                type="button" role="tab">
                <i class="bi bi-tags"></i> Categorias
            </button>
        </li>
        <li class="nav-item" role="presentation">
            <button class="nav-link fw-bold" id="adicionais-tab" data-bs-toggle="tab" data-bs-target="#adicionais"
                type="button" role="tab">
                <i class="bi bi-plus-circle"></i> Adicionais / Sabores
            </button>
        </li>
    </ul>

    <div class="tab-content" id="myTabContent">

        <!-- ========================================================= -->
        <!-- ABA DE PRODUTOS -->
        <!-- ========================================================= -->
        <div class="tab-pane fade show active" id="produtos" role="tabpanel">
            <div class="row">
                <!-- Formulário de Novo Produto -->
                <div class="col-md-4">
                    <div class="card shadow-sm border-0">
                        <div class="card-header bg-dark text-white fw-bold">Novo Produto</div>
                        <div class="card-body">
                            <form action="<?= BASE_URL ?>/cardapio/salvarProduto" method="POST"
                                enctype="multipart/form-data">
                                <div class="mb-2">
                                    <label class="form-label">Categoria</label>
                                    <select name="categoria_id" class="form-select form-select-sm" required>
                                        <option value="">Selecione...</option>
                                        <?php foreach ($categorias as $cat): ?>
                                            <option value="<?= $cat['id'] ?>">
                                                <?= $cat['categoria_pai_id'] ? '↳ ' : '' ?>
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
                                    <label class="form-label">Imagem do Produto</label>
                                    <input type="file" name="imagem" class="form-control form-control-sm" accept="image/*">
                                </div>

                                <div class="row mb-2">
                                    <div class="col-6">
                                        <label class="form-label">Tempo Prep. (min)</label>
                                        <input type="number" name="tempo_preparo_min" class="form-control form-control-sm"
                                            placeholder="Ex: 15">
                                    </div>
                                    <div class="col-6">
                                        <label class="form-label">Setor de Produção</label>
                                        <select name="setor_producao" class="form-select form-select-sm" required>
                                            <option value="cozinha">Cozinha (Pratos)</option>
                                            <option value="bar">Bar (Drinks / Cafés)</option>
                                            <option value="direto">Direto (Sem Preparo)</option>
                                        </select>
                                    </div>
                                </div>

                                <div class="form-check form-switch mb-2">
                                    <input class="form-check-input" type="checkbox" name="controla_estoque" id="chk-estoque"
                                        onchange="toggleEstoque()">
                                    <label class="form-check-label small fw-bold text-primary" for="chk-estoque">Controlar
                                        Estoque</label>
                                </div>

                                <div class="mb-2 p-2 bg-light border rounded" id="div-estoque" style="display: none;">
                                    <label class="form-label text-primary fw-bold mb-1">Estoque Inicial</label>
                                    <input type="number" step="1" name="estoque_atual" id="input-estoque"
                                        class="form-control form-control-sm" placeholder="Ex: 20" disabled>
                                </div>

                                <div class="form-check form-switch mb-2">
                                    <input class="form-check-input" type="checkbox" name="vende_por_peso" id="chk-peso"
                                        onchange="togglePeso()">
                                    <label class="form-check-label small" for="chk-peso">Vende por Peso (KG)</label>
                                </div>

                                <div class="form-check form-switch mb-2">
                                    <input class="form-check-input" type="checkbox" name="destaque" id="chk-destaque">
                                    <label class="form-check-label small" for="chk-destaque">Destaque no Cardápio</label>
                                </div>

                                <!-- Promoção do Produto (sem variação) -->
                                <div class="form-check form-switch mb-2 mt-3">
                                    <input class="form-check-input" type="checkbox" name="em_promocao" id="chk-promo-novo"
                                        onchange="togglePromo('novo')">
                                    <label class="form-check-label small fw-bold text-danger" for="chk-promo-novo">Produto
                                        em Promoção</label>
                                </div>

                                <div id="div-promo-novo" style="display: none;" class="border rounded p-2 mb-2 bg-light">
                                    <div class="row g-2 mb-2">
                                        <div class="col-6">
                                            <select name="tipo_promocao" class="form-select form-select-sm">
                                                <option value="valor_fixo">Valor Fixo (R$)</option>
                                                <option value="porcentagem">Porcentagem (%)</option>
                                            </select>
                                        </div>
                                        <div class="col-6">
                                            <input type="text" name="valor_promocao" class="form-control form-control-sm"
                                                placeholder="Valor Promo">
                                        </div>
                                    </div>
                                    <div class="row g-2">
                                        <div class="col-6"><input type="time" name="promo_hora_inicio"
                                                class="form-control form-control-sm" title="Início"></div>
                                        <div class="col-6"><input type="time" name="promo_hora_fim"
                                                class="form-control form-control-sm" title="Fim"></div>
                                    </div>
                                    <small class="text-muted">Horários opcionais (Happy Hour).</small>
                                </div>

                                <button type="submit" class="btn btn-success btn-sm w-100 fw-bold mt-2">Cadastrar
                                    Produto</button>
                            </form>
                        </div>
                    </div>
                </div>

                <!-- Tabela de Produtos -->
                <div class="col-md-8">
                    <div class="card shadow-sm border-0">
                        <div class="card-body p-0" style="max-height: 75vh; overflow-y: auto;">
                            <table class="table table-hover mb-0">
                                <thead class="table-light sticky-top" style="z-index: 1;">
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
                                                    data-bs-target="#modalEditar<?= $p['id'] ?>">Editar</button>
                                                <button class="btn btn-sm btn-outline-info" data-bs-toggle="modal"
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

        <!-- ========================================================= -->
        <!-- ABA DE CATEGORIAS -->
        <!-- ========================================================= -->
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
                                <div class="mb-3">
                                    <label class="form-label">Pertence a (Opcional)</label>
                                    <select name="categoria_pai_id" class="form-select">
                                        <option value="">Nenhuma (Categoria Principal)</option>
                                        <?php foreach ($categoriasPais as $cp): ?>
                                            <option value="<?= $cp['id'] ?>">
                                                <?= $cp['nome'] ?>
                                            </option>
                                        <?php endforeach; ?>
                                    </select>
                                </div>
                                <button type="submit" class="btn btn-primary w-100 fw-bold">Cadastrar Categoria</button>
                            </form>
                        </div>
                    </div>
                </div>

                <div class="col-md-8">
                    <div class="card shadow-sm border-0">
                        <div class="card-body p-0" style="max-height: 75vh; overflow-y: auto;">
                            <table class="table table-hover mb-0">
                                <thead class="table-light sticky-top" style="z-index: 1;">
                                    <tr>
                                        <th>Nome da Categoria</th>
                                        <th>Tipo</th>
                                        <th class="text-end">Ações</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <?php foreach ($categorias as $c): ?>
                                        <tr>
                                            <td class="fw-bold">
                                                <?php if ($c['categoria_pai_id']): ?>
                                                    <i class="bi bi-arrow-return-right text-muted ms-3"></i>
                                                <?php endif; ?>
                                                <?= $c['nome'] ?>
                                            </td>
                                            <td>
                                                <?php if ($c['pai_nome']): ?>
                                                    <span class="badge bg-secondary">Filha de:
                                                        <?= $c['pai_nome'] ?>
                                                    </span>
                                                <?php else: ?>
                                                    <span class="badge bg-dark">Principal</span>
                                                <?php endif; ?>
                                            </td>
                                            <td class="text-end">
                                                <button class="btn btn-sm btn-outline-primary" data-bs-toggle="modal"
                                                    data-bs-target="#modalEditarCat<?= $c['id'] ?>">Editar</button>
                                                <a href="<?= BASE_URL ?>/cardapio/excluirCategoria/<?= $c['id'] ?>"
                                                    class="btn btn-sm btn-outline-danger"
                                                    onclick="return confirm('Excluir categoria?');">Excluir</a>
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

        <!-- ========================================================= -->
        <!-- ABA DE ADICIONAIS / SABORES -->
        <!-- ========================================================= -->
        <div class="tab-pane fade" id="adicionais" role="tabpanel">
            <div class="row">
                <div class="col-md-4">
                    <!-- Novo Grupo -->
                    <div class="card shadow-sm border-0 mb-3">
                        <div class="card-header bg-dark text-white fw-bold">Novo Grupo de Adicionais</div>
                        <div class="card-body">
                            <form action="<?= BASE_URL ?>/cardapio/salvarGrupo" method="POST">
                                <div class="mb-2">
                                    <label class="form-label">Nome do Grupo</label>
                                    <input type="text" name="nome" class="form-control form-control-sm"
                                        placeholder="Ex: Sabores da Pizza" required>
                                </div>
                                <div class="row mb-2">
                                    <div class="col-6">
                                        <label class="form-label">Mín. Escolhas</label>
                                        <input type="number" name="min_escolhas" class="form-control form-control-sm"
                                            value="0" required>
                                    </div>
                                    <div class="col-6">
                                        <label class="form-label">Máx. Escolhas</label>
                                        <input type="number" name="max_escolhas" class="form-control form-control-sm"
                                            value="1" required>
                                    </div>
                                </div>
                                <div class="mb-2">
                                    <label class="form-label">Regra de Preço</label>
                                    <select name="regra_calculo" class="form-select form-select-sm">
                                        <option value="soma">Somar os valores (Adicionais)</option>
                                        <option value="maior_valor">Cobrar o Maior Valor (Pizza)</option>
                                        <option value="media">Calcular a Média (Pizza)</option>
                                    </select>
                                </div>
                                <div class="form-check form-switch mb-3">
                                    <input class="form-check-input" type="checkbox" name="obrigatorio" id="chk-obrig">
                                    <label class="form-check-label small" for="chk-obrig">Escolha Obrigatória</label>
                                </div>
                                <button type="submit" class="btn btn-primary w-100 fw-bold btn-sm">Criar Grupo</button>
                            </form>
                        </div>
                    </div>

                    <!-- Novo Item -->
                    <div class="card shadow-sm border-0">
                        <div class="card-header bg-success text-white fw-bold">Adicionar Item ao Grupo</div>
                        <div class="card-body">
                            <form action="<?= BASE_URL ?>/cardapio/salvarItemComplemento" method="POST">
                                <div class="mb-2">
                                    <label class="form-label">Grupo</label>
                                    <select name="grupo_id" class="form-select form-select-sm" required>
                                        <option value="">Selecione...</option>
                                        <?php foreach ($grupos_complementos as $g): ?>
                                            <option value="<?= $g['id'] ?>">
                                                <?= $g['nome'] ?>
                                            </option>
                                        <?php endforeach; ?>
                                    </select>
                                </div>
                                <div class="mb-2">
                                    <label class="form-label">Nome do Item</label>
                                    <input type="text" name="nome" class="form-control form-control-sm"
                                        placeholder="Ex: Bacon" required>
                                </div>
                                <div class="mb-3">
                                    <label class="form-label">Preço Adicional (R$)</label>
                                    <input type="text" name="preco" class="form-control form-control-sm"
                                        placeholder="Ex: 5.00" required>
                                </div>
                                <button type="submit" class="btn btn-success w-100 fw-bold btn-sm">Adicionar Item</button>
                            </form>
                        </div>
                    </div>
                </div>

                <!-- Lista de Grupos -->
                <div class="col-md-8">
                    <?php foreach ($grupos_complementos as $grupo): ?>
                        <div class="card shadow-sm border-0 mb-3">
                            <div class="card-header bg-light d-flex justify-content-between align-items-center">
                                <div>
                                    <strong>
                                        <?= $grupo['nome'] ?>
                                    </strong>
                                    <span class="badge bg-secondary ms-2">Escolha:
                                        <?= $grupo['min'] ?> a
                                        <?= $grupo['max'] ?>
                                    </span>
                                    <span class="badge bg-info text-dark ms-1">
                                        <?= ucfirst($grupo['regra'] ?? 'soma') ?>
                                    </span>
                                    <?php if (!empty($grupo['obrigatorio'])): ?>
                                        <span class="badge bg-danger ms-1">Obrigatório</span>
                                    <?php endif; ?>
                                </div>
                                <div>
                                    <button class="btn btn-sm btn-outline-primary" data-bs-toggle="modal"
                                        data-bs-target="#modalEditarGrupo<?= $grupo['id'] ?>">Editar</button>
                                    <a href="<?= BASE_URL ?>/cardapio/excluirGrupo/<?= $grupo['id'] ?>"
                                        class="btn btn-sm btn-outline-danger"
                                        onclick="return confirm('Excluir este grupo?');">Excluir</a>
                                </div>
                            </div>
                            <div class="card-body p-0">
                                <table class="table table-sm mb-0">
                                    <tbody>
                                        <?php if (empty($grupo['itens'])): ?>
                                            <tr>
                                                <td class="text-center text-muted py-3">Nenhum item cadastrado.</td>
                                            </tr>
                                        <?php endif; ?>
                                        <?php foreach ($grupo['itens'] as $item): ?>
                                            <tr>
                                                <td class="ps-3">
                                                    <?= $item['nome'] ?>
                                                </td>
                                                <td class="text-end text-success fw-bold">R$
                                                    <?= number_format($item['preco'], 2, ',', '.') ?>
                                                </td>
                                                <td class="text-end pe-3" style="width: 120px;">
                                                    <button class="btn btn-sm text-primary p-0 me-2" data-bs-toggle="modal"
                                                        data-bs-target="#modalEditarItem<?= $item['id'] ?>"><i
                                                            class="bi bi-pencil"></i></button>
                                                    <a href="<?= BASE_URL ?>/cardapio/excluirItemComplemento/<?= $item['id'] ?>"
                                                        class="btn btn-sm text-danger p-0"
                                                        onclick="return confirm('Excluir este item?');"><i
                                                            class="bi bi-trash"></i></a>
                                                </td>
                                            </tr>
                                        <?php endforeach; ?>
                                    </tbody>
                                </table>
                            </div>
                        </div>
                    <?php endforeach; ?>
                </div>
            </div>
        </div>

    </div><!-- Fim tab-content -->

    <!-- ========================================================= -->
    <!-- MODAIS DE EDIÇÃO DE PRODUTOS E VARIAÇÕES -->
    <!-- ========================================================= -->
    <?php foreach ($produtos as $p): ?>

        <!-- Modal de Edição do Produto -->
        <div class="modal fade" id="modalEditar<?= $p['id'] ?>" tabindex="-1">
            <div class="modal-dialog modal-lg">
                <div class="modal-content">
                    <div class="modal-header bg-primary text-white">
                        <h5 class="modal-title"><i class="bi bi-pencil-square"></i> Editar Produto:
                            <?= $p['nome'] ?>
                        </h5>
                        <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>
                    </div>
                    <form action="<?= BASE_URL ?>/cardapio/editarProduto" method="POST" enctype="multipart/form-data">
                        <input type="hidden" name="id" value="<?= $p['id'] ?>">
                        <div class="modal-body">
                            <div class="row">
                                <div class="col-md-6 mb-2">
                                    <label class="form-label">Categoria</label>
                                    <select name="categoria_id" class="form-select form-select-sm" required>
                                        <?php foreach ($categorias as $cat): ?>
                                            <option value="<?= $cat['id'] ?>" <?= $cat['id'] == $p['categoria_id'] ? 'selected' : '' ?>>
                                                <?= $cat['categoria_pai_id'] ? '↳ ' : '' ?>
                                                <?= $cat['nome'] ?>
                                            </option>
                                        <?php endforeach; ?>
                                    </select>
                                </div>
                                <div class="col-md-6 mb-2">
                                    <label class="form-label">Nome</label>
                                    <input type="text" name="nome" class="form-control form-control-sm"
                                        value="<?= $p['nome'] ?>" required>
                                </div>
                            </div>

                            <div class="row">
                                <div class="col-md-4 mb-2">
                                    <label class="form-label">Preço Base (R$)</label>
                                    <input type="text" name="preco" class="form-control form-control-sm"
                                        value="<?= $p['preco'] ?>" required>
                                </div>
                                <div class="col-md-4 mb-2">
                                    <label class="form-label">Tempo Prep. (min)</label>
                                    <input type="number" name="tempo_preparo_min" class="form-control form-control-sm"
                                        value="<?= $p['tempo_preparo_min'] ?>">
                                </div>
                                <div class="col-md-4 mb-2">
                                    <label class="form-label">Setor de Produção</label>
                                    <select name="setor_producao" class="form-select form-select-sm" required>
                                        <option value="cozinha" <?= $p['setor_producao'] == 'cozinha' ? 'selected' : '' ?>>Cozinha
                                        </option>
                                        <option value="bar" <?= $p['setor_producao'] == 'bar' ? 'selected' : '' ?>>Bar</option>
                                        <option value="direto" <?= $p['setor_producao'] == 'direto' ? 'selected' : '' ?>>Direto
                                            (Sem Preparo)</option>
                                    </select>
                                </div>
                            </div>

                            <div class="mb-2">
                                <label class="form-label">Imagem do Produto (Deixe em branco para manter)</label>
                                <input type="file" name="imagem" class="form-control form-control-sm" accept="image/*">
                                <?php if (!empty($p['imagem_url'])): ?>
                                    <small class="text-muted d-block mt-1">
                                        Imagem atual:
                                        <img src="<?= str_starts_with($p['imagem_url'], 'http') ? $p['imagem_url'] : BASE_URL . $p['imagem_url'] ?>"
                                            height="30" class="rounded">
                                    </small>
                                <?php endif; ?>
                            </div>

                            <!-- Grupos de Adicionais Vinculados -->
                            <div class="mb-2">
                                <label class="form-label fw-bold text-primary">Grupos de Adicionais Vinculados</label>
                                <div class="border rounded p-2 bg-light" style="max-height: 120px; overflow-y: auto;">
                                    <?php
                                    $db = \Core\Database::getInstance();
                                    $stmtVinculo = $db->prepare("SELECT grupo_complemento_id FROM produto_grupos_complementos WHERE produto_id = :id");
                                    $stmtVinculo->execute(['id' => $p['id']]);
                                    $vinculados = $stmtVinculo->fetchAll(\PDO::FETCH_COLUMN);

                                    foreach ($grupos_complementos as $grupo):
                                        $isChecked = in_array($grupo['id'], $vinculados) ? 'checked' : '';
                                    ?>
                                        <div class="form-check">
                                            <input class="form-check-input" type="checkbox" name="grupos_vinculados[]"
                                                value="<?= $grupo['id'] ?>" id="grupo-<?= $p['id'] ?>-<?= $grupo['id'] ?>"
                                                <?= $isChecked ?>>
                                            <label class="form-check-label small" for="grupo-<?= $p['id'] ?>-<?= $grupo['id'] ?>">
                                                <?= $grupo['nome'] ?>
                                            </label>
                                        </div>
                                    <?php endforeach; ?>
                                </div>
                            </div>

                            <div class="row mt-3">
                                <div class="col-md-4">
                                    <div class="form-check form-switch">
                                        <input class="form-check-input" type="checkbox" name="controla_estoque"
                                            id="edit-chk-estoque-<?= $p['id'] ?>" <?= $p['controla_estoque'] ? 'checked' : '' ?>
                                            onchange="toggleEstoqueEdit(
                                <?= $p['id'] ?>)">
                                        <label class="form-check-label small fw-bold"
                                            for="edit-chk-estoque-<?= $p['id'] ?>">Controlar Estoque</label>
                                    </div>
                                </div>
                                <div class="col-md-4">
                                    <div class="form-check form-switch">
                                        <input class="form-check-input" type="checkbox" name="vende_por_peso"
                                            <?= $p['vende_por_peso'] ? 'checked' : '' ?>>
                                        <label class="form-check-label small fw-bold">Vende por Peso (KG)</label>
                                    </div>
                                </div>
                                <div class="col-md-4">
                                    <div class="form-check form-switch">
                                        <input class="form-check-input" type="checkbox" name="destaque" <?= $p['destaque'] ? 'checked' : '' ?>>
                                        <label class="form-check-label small fw-bold">Destaque no Cardápio</label>
                                    </div>
                                </div>
                            </div>

                            <div class="mt-2 p-2 bg-light border rounded" id="edit-div-estoque-<?= $p['id'] ?>"
                                style="display: <?= $p['controla_estoque'] ? 'block' : 'none' ?>;">
                                <label class="form-label text-primary fw-bold mb-1">Estoque Atual</label>
                                <input type="number" step="1" name="estoque_atual" id="edit-input-estoque-<?= $p['id'] ?>"
                                    class="form-control form-control-sm" value="<?= $p['estoque_atual'] ?>"
                                    <?= $p['controla_estoque'] ? '' : 'disabled' ?>>
                            </div>

                            <!-- Promoção do Produto (aplicada apenas se não houver variações) -->
                            <div class="form-check form-switch mb-2 mt-3">
                                <input class="form-check-input" type="checkbox" name="em_promocao"
                                    id="edit-chk-promo-<?= $p['id'] ?>" <?= ($p['em_promocao'] === 't' || $p['em_promocao'] === true) ? 'checked' : '' ?> onchange="togglePromoEdit(
                        <?= $p['id'] ?>)">
                                <label class="form-check-label small fw-bold text-danger"
                                    for="edit-chk-promo-<?= $p['id'] ?>">Produto em Promoção (para produtos sem
                                    variação)</label>
                            </div>

                            <div class="p-2 bg-light border rounded" id="edit-div-promo-<?= $p['id'] ?>"
                                style="display: <?= ($p['em_promocao'] === 't' || $p['em_promocao'] === true) ? 'block' : 'none' ?>;">
                                <div class="row g-2 mb-2">
                                    <div class="col-6">
                                        <select name="tipo_promocao" class="form-select form-select-sm">
                                            <option value="valor_fixo" <?= ($p['tipo_promocao'] ?? '') == 'valor_fixo' ? 'selected' : '' ?>>Valor Fixo (R$)</option>
                                            <option value="porcentagem" <?= ($p['tipo_promocao'] ?? '') == 'porcentagem' ? 'selected' : '' ?>>Porcentagem (%)</option>
                                        </select>
                                    </div>
                                    <div class="col-6">
                                        <input type="text" name="valor_promocao" class="form-control form-control-sm"
                                            value="<?= $p['valor_promocao'] ?? '' ?>" placeholder="Valor Promo">
                                    </div>
                                </div>
                                <div class="row g-2">
                                    <div class="col-6"><input type="time" name="promo_hora_inicio"
                                            class="form-control form-control-sm" value="<?= $p['promo_hora_inicio'] ?? '' ?>">
                                    </div>
                                    <div class="col-6"><input type="time" name="promo_hora_fim"
                                            class="form-control form-control-sm" value="<?= $p['promo_hora_fim'] ?? '' ?>">
                                    </div>
                                </div>
                            </div>
                        </div>
                        <div class="modal-footer bg-light">
                            <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancelar</button>
                            <button type="submit" class="btn btn-primary fw-bold">Salvar Alterações</button>
                        </div>
                    </form>
                </div>
            </div>
        </div>

        <!-- Modal de Variações -->
        <div class="modal fade" id="modalVariacao<?= $p['id'] ?>" tabindex="-1">
            <div class="modal-dialog modal-lg">
                <div class="modal-content">
                    <div class="modal-header bg-dark text-white">
                        <h5 class="modal-title">Variações:
                            <?= $p['nome'] ?>
                        </h5>
                        <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>
                    </div>
                    <div class="modal-body">
                        <!-- Formulário AJAX de Nova Variação (com promoção individual) -->
                        <form class="form-add-variacao" data-produto-id="<?= $p['id'] ?>">
                            <input type="hidden" name="produto_id" value="<?= $p['id'] ?>">
                            <div class="row g-2 mb-2">
                                <div class="col-4"><input type="text" name="nome"
                                        class="form-control form-control-sm input-nome" placeholder="Ex: 600ml" required></div>
                                <div class="col-3"><input type="text" name="preco"
                                        class="form-control form-control-sm input-preco" placeholder="Preço" required></div>
                                <div class="col-5">
                                    <div class="form-check form-switch mt-1">
                                        <input class="form-check-input" type="checkbox" name="controla_estoque_var"
                                            id="chk-var-<?= $p['id'] ?>"
                                            onchange="document.getElementById('inp-var-<?= $p['id'] ?>').disabled = !this.checked">
                                        <label class="form-check-label small" for="chk-var-<?= $p['id'] ?>">Controlar
                                            Estoque</label>
                                    </div>
                                </div>
                            </div>
                            <div class="row g-2 mb-2">
                                <div class="col-4"><input type="number" name="estoque_var" id="inp-var-<?= $p['id'] ?>"
                                        class="form-control form-control-sm" placeholder="Qtd Estoque" disabled></div>
                                <div class="col-8">
                                    <div class="form-check form-switch mt-1">
                                        <input class="form-check-input" type="checkbox" name="em_promocao_var"
                                            id="chk-promo-var-<?= $p['id'] ?>"
                                            onchange="document.getElementById('campos-promo-var-<?= $p['id'] ?>').style.display = this.checked ? 'block' : 'none'">
                                        <label class="form-check-label small fw-bold text-danger"
                                            for="chk-promo-var-<?= $p['id'] ?>">Variação em Promoção</label>
                                    </div>
                                </div>
                            </div>

                            <div id="campos-promo-var-<?= $p['id'] ?>" style="display:none;"
                                class="border rounded p-2 mb-2 bg-light">
                                <div class="row g-2">
                                    <div class="col-6">
                                        <select name="tipo_promocao_var" class="form-select form-select-sm">
                                            <option value="valor_fixo">Valor Fixo (R$)</option>
                                            <option value="porcentagem">Porcentagem (%)</option>
                                        </select>
                                    </div>
                                    <div class="col-6">
                                        <input type="text" name="valor_promocao_var" class="form-control form-control-sm"
                                            placeholder="Valor Promo">
                                    </div>
                                    <div class="col-6">
                                        <input type="time" name="promo_hora_inicio_var" class="form-control form-control-sm"
                                            title="Início (opcional)">
                                    </div>
                                    <div class="col-6">
                                        <input type="time" name="promo_hora_fim_var" class="form-control form-control-sm"
                                            title="Fim (opcional)">
                                    </div>
                                </div>
                            </div>

                            <button type="submit" class="btn btn-primary btn-sm mb-3">+ Adicionar Variação</button>
                        </form>

                        <hr>
                        <h6 class="text-muted mb-2">Variações Cadastradas:</h6>
                        <ul class="list-group list-group-flush" id="lista-var-<?= $p['id'] ?>">
                            <?php if (empty($p['variacoes'])): ?>
                                <li class="list-group-item text-muted text-center small py-2 lista-vazia">Nenhuma variação
                                    cadastrada.</li>
                            <?php else: ?>
                                <?php foreach ($p['variacoes'] as $v): ?>
                                    <?php
                                    $varPromo = ($v['em_promocao'] === 't' || $v['em_promocao'] === true);
                                    $varControla = ($v['controla_estoque'] === 't' || $v['controla_estoque'] === true);
                                    ?>
                                    <li class="list-group-item d-flex justify-content-between align-items-center py-2">
                                        <div>
                                            <strong>
                                                <?= $v['nome'] ?>
                                            </strong>
                                            <?php if ($varPromo): ?>
                                                <span class="badge bg-danger ms-1" style="font-size:0.65rem;">
                                                    Promo
                                                    <?= $v['tipo_promocao'] === 'porcentagem' ? $v['valor_promocao'] . '%' : 'R$ ' . number_format($v['valor_promocao'], 2, ',', '.') ?>
                                                </span>
                                            <?php endif; ?>
                                            <?php if ($varControla): ?>
                                                <span class="badge bg-secondary ms-1" style="font-size:0.65rem;">Estoque:
                                                    <?= (float) $v['estoque_atual'] ?>
                                                </span>
                                            <?php endif; ?>
                                        </div>
                                        <div class="d-flex align-items-center">
                                            <span class="text-success fw-bold me-3">R$
                                                <?= number_format($v['preco'], 2, ',', '.') ?>
                                            </span>
                                            <button type="button" class="btn btn-sm btn-outline-danger py-0 px-2"
                                                onclick="abrirPromocaoVariacao(<?= $v['id'] ?>, '<?= addslashes($v['nome']) ?>', <?= $varPromo ? 'true' : 'false' ?>, '<?= $v['tipo_promocao'] ?? 'valor_fixo' ?>', '<?= $v['valor_promocao'] ?? '' ?>', '<?= $v['promo_hora_inicio'] ?? '' ?>', '<?= $v['promo_hora_fim'] ?? '' ?>')">
                                                Promo
                                            </button>
                                        </div>
                                    </li>
                                <?php endforeach; ?>
                            <?php endif; ?>
                        </ul>
                    </div>
                </div>
            </div>
        </div>

    <?php endforeach; ?>

    <!-- ========================================================= -->
    <!-- MODAIS DE EDIÇÃO DE CATEGORIAS -->
    <!-- ========================================================= -->
    <?php foreach ($categorias as $c): ?>
        <div class="modal fade" id="modalEditarCat<?= $c['id'] ?>" tabindex="-1">
            <div class="modal-dialog">
                <div class="modal-content">
                    <div class="modal-header bg-primary text-white">
                        <h5 class="modal-title">Editar Categoria</h5>
                        <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>
                    </div>
                    <form action="<?= BASE_URL ?>/cardapio/editarCategoria" method="POST">
                        <input type="hidden" name="id" value="<?= $c['id'] ?>">
                        <div class="modal-body">
                            <div class="mb-3">
                                <label class="form-label">Nome da Categoria</label>
                                <input type="text" name="nome" class="form-control" value="<?= $c['nome'] ?>" required>
                            </div>
                            <div class="mb-3">
                                <label class="form-label">Categoria Pai (Opcional)</label>
                                <select name="categoria_pai_id" class="form-select">
                                    <option value="">Nenhuma (Principal)</option>
                                    <?php foreach ($categoriasPais as $cp): ?>
                                        <?php if ($cp['id'] == $c['id'])
                                            continue; ?>
                                        <option value="<?= $cp['id'] ?>" <?= $cp['id'] == $c['categoria_pai_id'] ? 'selected' : '' ?>>
                                            <?= $cp['nome'] ?>
                                        </option>
                                    <?php endforeach; ?>
                                </select>
                            </div>
                        </div>
                        <div class="modal-footer">
                            <button type="submit" class="btn btn-primary">Salvar</button>
                        </div>
                    </form>
                </div>
            </div>
        </div>
    <?php endforeach; ?>

    <!-- ========================================================= -->
    <!-- MODAIS DE EDIÇÃO DE GRUPOS E ITENS DE ADICIONAIS -->
    <!-- ========================================================= -->
    <?php foreach ($grupos_complementos as $grupo): ?>

        <!-- Modal Editar Grupo -->
        <div class="modal fade" id="modalEditarGrupo<?= $grupo['id'] ?>" tabindex="-1">
            <div class="modal-dialog">
                <div class="modal-content">
                    <form action="<?= BASE_URL ?>/cardapio/editarGrupo" method="POST">
                        <input type="hidden" name="id" value="<?= $grupo['id'] ?>">
                        <div class="modal-header bg-primary text-white">
                            <h5 class="modal-title">Editar Grupo</h5>
                            <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>
                        </div>
                        <div class="modal-body">
                            <div class="mb-2">
                                <label class="form-label">Nome</label>
                                <input type="text" name="nome" class="form-control" value="<?= $grupo['nome'] ?>" required>
                            </div>
                            <div class="row mb-2">
                                <div class="col-6"><label class="form-label">Mín.</label><input type="number"
                                        name="min_escolhas" class="form-control" value="<?= $grupo['min'] ?>" required></div>
                                <div class="col-6"><label class="form-label">Máx.</label><input type="number"
                                        name="max_escolhas" class="form-control" value="<?= $grupo['max'] ?>" required></div>
                            </div>
                            <div class="mb-2">
                                <label class="form-label">Regra de Preço</label>
                                <select name="regra_calculo" class="form-select">
                                    <option value="soma" <?= ($grupo['regra'] ?? 'soma') == 'soma' ? 'selected' : '' ?>>Somar
                                        Valores</option>
                                    <option value="maior_valor" <?= ($grupo['regra'] ?? '') == 'maior_valor' ? 'selected' : '' ?>>Maior Valor</option>
                                    <option value="media" <?= ($grupo['regra'] ?? '') == 'media' ? 'selected' : '' ?>>Média
                                    </option>
                                </select>
                            </div>
                            <div class="form-check form-switch">
                                <input class="form-check-input" type="checkbox" name="obrigatorio" value="1"
                                    <?= !empty($grupo['obrigatorio']) ? 'checked' : '' ?>>
                                <label class="form-check-label">Obrigatório</label>
                            </div>
                        </div>
                        <div class="modal-footer"><button type="submit" class="btn btn-primary">Salvar</button></div>
                    </form>
                </div>
            </div>
        </div>

        <!-- Modais Editar Item -->
        <?php foreach ($grupo['itens'] as $item): ?>
            <div class="modal fade" id="modalEditarItem<?= $item['id'] ?>" tabindex="-1">
                <div class="modal-dialog">
                    <div class="modal-content">
                        <form action="<?= BASE_URL ?>/cardapio/editarItemComplemento" method="POST">
                            <input type="hidden" name="id" value="<?= $item['id'] ?>">
                            <div class="modal-header bg-primary text-white">
                                <h5 class="modal-title">Editar Item</h5>
                                <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>
                            </div>
                            <div class="modal-body">
                                <div class="mb-2"><label class="form-label">Nome</label><input type="text" name="nome"
                                        class="form-control" value="<?= $item['nome'] ?>" required></div>
                                <div class="mb-2"><label class="form-label">Preço (R$)</label><input type="text" name="preco"
                                        class="form-control" value="<?= number_format($item['preco'], 2, '.', '') ?>" required>
                                </div>
                            </div>
                            <div class="modal-footer"><button type="submit" class="btn btn-primary">Salvar</button></div>
                        </form>
                    </div>
                </div>
            </div>
        <?php endforeach; ?>

    <?php endforeach; ?>

    <!-- ========================================================= -->
    <!-- MODAL ÚNICO DE PROMOÇÃO DA VARIAÇÃO -->
    <!-- ========================================================= -->
    <div class="modal fade" id="modalPromoVariacao" tabindex="-1">
        <div class="modal-dialog modal-sm">
            <div class="modal-content">
                <form id="form-promo-variacao">
                    <input type="hidden" name="variacao_id" id="promo-var-id">
                    <div class="modal-header bg-danger text-white py-2">
                        <h6 class="modal-title">Promoção: <span id="promo-var-nome"></span></h6>
                        <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>
                    </div>
                    <div class="modal-body">
                        <div class="form-check form-switch mb-2">
                            <input class="form-check-input" type="checkbox" name="em_promocao_var" id="promo-var-ativa">
                            <label class="form-check-label small fw-bold" for="promo-var-ativa">Ativar Promoção</label>
                        </div>
                        <div id="promo-var-campos">
                            <div class="mb-2">
                                <select name="tipo_promocao_var" id="promo-var-tipo" class="form-select form-select-sm">
                                    <option value="valor_fixo">Valor Fixo (R$)</option>
                                    <option value="porcentagem">Porcentagem (%)</option>
                                </select>
                            </div>
                            <div class="mb-2">
                                <input type="text" name="valor_promocao_var" id="promo-var-valor"
                                    class="form-control form-control-sm" placeholder="Valor Promocional">
                            </div>
                            <div class="row g-2">
                                <div class="col-6"><input type="time" name="promo_hora_inicio_var" id="promo-var-inicio"
                                        class="form-control form-control-sm" title="Início"></div>
                                <div class="col-6"><input type="time" name="promo_hora_fim_var" id="promo-var-fim"
                                        class="form-control form-control-sm" title="Fim"></div>
                            </div>
                            <small class="text-muted">Horários opcionais (Happy Hour).</small>
                        </div>
                    </div>
                    <div class="modal-footer py-1">
                        <button type="submit" class="btn btn-danger btn-sm fw-bold">Salvar Promoção</button>
                    </div>
                </form>
            </div>
        </div>
    </div>
</div>

<!-- ========================================================= -->
<!-- SCRIPTS -->
<!-- ========================================================= -->
<script>
    // 1. Mantém a aba ativa após salvar
    document.addEventListener("DOMContentLoaded", function() {
        const urlParams = new URLSearchParams(window.location.search);
        const tabName = urlParams.get('tab');
        if (tabName) {
            const tabButton = document.getElementById(tabName + '-tab');
            if (tabButton) {
                const tab = new bootstrap.Tab(tabButton);
                tab.show();
            }
        }
    });

    // 2. Toggle de Estoque / Peso / Promoção no cadastro de produto
    function toggleEstoque() {
        const chkEstoque = document.getElementById('chk-estoque');
        const chkPeso = document.getElementById('chk-peso');
        const divEstoque = document.getElementById('div-estoque');
        const inputEstoque = document.getElementById('input-estoque');

        if (chkEstoque.checked) {
            divEstoque.style.display = 'block';
            inputEstoque.disabled = false;
            chkPeso.checked = false;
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
            chkEstoque.checked = false;
            toggleEstoque();
        }
    }

    function togglePromo(id) {
        const chk = document.getElementById('chk-promo-' + id);
        const div = document.getElementById('div-promo-' + id);
        if (chk && div) {
            div.style.display = chk.checked ? 'block' : 'none';
        }
    }

    // 3. Toggle de Estoque / Promoção no modal de Editar Produto
    function toggleEstoqueEdit(id) {
        const chk = document.getElementById('edit-chk-estoque-' + id);
        const div = document.getElementById('edit-div-estoque-' + id);
        const input = document.getElementById('edit-input-estoque-' + id);

        if (chk.checked) {
            div.style.display = 'block';
            input.disabled = false;
        } else {
            div.style.display = 'none';
            input.disabled = true;
            input.value = '';
        }
    }

    function togglePromoEdit(id) {
        const chk = document.getElementById('edit-chk-promo-' + id);
        const div = document.getElementById('edit-div-promo-' + id);
        if (chk && div) {
            div.style.display = chk.checked ? 'block' : 'none';
        }
    }

    // 4. AJAX para adicionar variação sem fechar o modal
    document.addEventListener("DOMContentLoaded", function() {
        const formsVariacoes = document.querySelectorAll('.form-add-variacao');

        formsVariacoes.forEach(form => {
            form.addEventListener('submit', function(e) {
                e.preventDefault();

                const produtoId = this.dataset.produtoId;
                const formData = new FormData(this);
                const btnSubmit = this.querySelector('button[type="submit"]');

                btnSubmit.disabled = true;
                btnSubmit.innerText = '...';

                fetch('<?= BASE_URL ?>/cardapio/salvarVariacao', {
                        method: 'POST',
                        headers: {
                            'X-Requested-With': 'XMLHttpRequest'
                        },
                        body: formData
                    })
                    .then(res => res.json())
                    .then(data => {
                        if (data.success) {
                            this.querySelector('.input-nome').value = '';
                            this.querySelector('.input-preco').value = '';
                            const chkPromo = this.querySelector('input[name="em_promocao_var"]');
                            if (chkPromo) {
                                chkPromo.checked = false;
                                document.getElementById('campos-promo-var-' + produtoId).style.display = 'none';
                            }

                            const lista = document.getElementById('lista-var-' + produtoId);
                            const vazia = lista.querySelector('.lista-vazia');
                            if (vazia) vazia.remove();

                            const precoFormatado = parseFloat(data.preco).toFixed(2).replace('.', ',');
                            let promoBadge = '';
                            if (data.em_promocao) {
                                let valPromo = data.tipo_promocao === 'porcentagem' ?
                                    data.valor_promocao + '%' :
                                    'R$ ' + parseFloat(data.valor_promocao).toFixed(2).replace('.', ',');
                                promoBadge = `<span class="badge bg-danger ms-1" style="font-size:0.65rem;">Promo ${valPromo}</span>`;
                            }

                            let btnPromo = '';
                            if (data.variacao_id) {
                                btnPromo = `<button type="button" class="btn btn-sm btn-outline-danger py-0 px-2" 
                                onclick="abrirPromocaoVariacao(${data.variacao_id}, '${data.nome.replace(/'/g, "\\'")}', ${data.em_promocao ? 'true' : 'false'}, '${data.tipo_promocao || 'valor_fixo'}', '${data.valor_promocao || ''}', '${data.hora_inicio || ''}', '${data.hora_fim || ''}')">Promo</button>`;
                            }

                            lista.innerHTML += `
                            <li class="list-group-item d-flex justify-content-between align-items-center py-2">
                                <div>
                                    <strong>${data.nome}</strong> ${promoBadge}
                                </div>
                                <div class="d-flex align-items-center">
                                    <span class="text-success fw-bold me-3">R$ ${precoFormatado}</span>
                                    ${btnPromo}
                                </div>
                            </li>
                        `;
                        } else {
                            alert('Erro ao salvar: ' + (data.erro || 'Erro desconhecido'));
                        }
                    })
                    .catch(err => {
                        console.error(err);
                        alert('Erro de comunicação com o servidor.');
                    })
                    .finally(() => {
                        btnSubmit.disabled = false;
                        btnSubmit.innerText = '+ Adicionar Variação';
                    });
            });
        });
    });

    // 5. Modal de Promoção da Variação Existente
    function abrirPromocaoVariacao(id, nome, ativa, tipo, valor, inicio, fim) {
        document.getElementById('promo-var-id').value = id;
        document.getElementById('promo-var-nome').innerText = nome;
        document.getElementById('promo-var-ativa').checked = (ativa === true || ativa === 't');
        document.getElementById('promo-var-tipo').value = tipo || 'valor_fixo';
        document.getElementById('promo-var-valor').value = valor || '';
        document.getElementById('promo-var-inicio').value = inicio || '';
        document.getElementById('promo-var-fim').value = fim || '';
        new bootstrap.Modal(document.getElementById('modalPromoVariacao')).show();
    }

    const formPromoVar = document.getElementById('form-promo-variacao');
    if (formPromoVar) {
        formPromoVar.addEventListener('submit', function(e) {
            e.preventDefault();
            const formData = new FormData(this);
            fetch('<?= BASE_URL ?>/cardapio/salvarPromocaoVariacao', {
                    method: 'POST',
                    headers: {
                        'X-Requested-With': 'XMLHttpRequest'
                    },
                    body: formData
                })
                .then(r => r.json())
                .then(data => {
                    if (data.success) {
                        window.location.reload();
                    } else {
                        alert('Erro ao salvar promoção da variação.');
                    }
                })
                .catch(() => alert('Erro de comunicação.'));
        });
    }
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>