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
    <li class="nav-item" role="presentation">
        <button class="nav-link fw-bold" id="adicionais-tab" data-bs-toggle="tab" data-bs-target="#adicionais" type="button" role="tab"><i class="bi bi-plus-circle"></i> Adicionais / Sabores</button>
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
                        <form action="<?= BASE_URL ?>/cardapio/salvarProduto" method="POST" enctype="multipart/form-data">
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
                                <label class="form-label">Imagem do Produto (Opcional)</label>
                                <input type="file" name="imagem" class="form-control form-control-sm" accept="image/*">
                            </div>
                            <div class="row mb-2">
                                <div class="col-6">
                                    <label class="form-label">Tempo Prep. (min)</label>
                                    <input type="number" name="tempo_preparo_min" class="form-control form-control-sm"
                                        placeholder="Ex: 15">
                                </div>

                                <label class="form-label">Setor de Produção</label>
                                <select name="setor_producao" class="form-select form-select-sm" required>
                                    <option value="cozinha">Cozinha (Pratos)</option>
                                    <option value="bar">Bar (Drinks / Cafés)</option>
                                    <option value="direto">Sem Preparo (Latas/Garrafas)</option>
                                </select>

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

                            <!-- Adicione dentro do formulário, antes do botão de salvar -->
                            <div class="form-check form-switch mb-2 mt-3">
                                <input class="form-check-input" type="checkbox" name="em_promocao" id="chk_promo_<?= $p['id'] ?? '' ?>" <?= (isset($p['em_promocao']) && $p['em_promocao']) ? 'checked' : '' ?> onchange="togglePromo('<?= $p['id'] ?? '' ?>')">
                                <label class="form-check-label small fw-bold text-danger" for="chk_promo_<?= $p['id'] ?? '' ?>">Produto em Promoção</label>
                            </div>

                            <div class="row mb-2" id="div_promo_<?= $p['id'] ?? '' ?>" style="display: <?= (isset($p['em_promocao']) && $p['em_promocao']) ? 'flex' : 'none' ?>;">
                                <div class="col-6">
                                    <label class="form-label">Tipo</label>
                                    <select name="tipo_promocao" class="form-select form-select-sm">
                                        <option value="porcentagem" <?= (isset($p['tipo_promocao']) && $p['tipo_promocao'] == 'porcentagem') ? 'selected' : '' ?>>Porcentagem (%)</option>
                                        <option value="valor_fixo" <?= (isset($p['tipo_promocao']) && $p['tipo_promocao'] == 'valor_fixo') ? 'selected' : '' ?>>Valor Fixo (R$)</option>
                                    </select>
                                </div>
                                <div class="col-6">
                                    <label class="form-label">Valor Promocional</label>
                                    <input type="text" name="valor_promocao" class="form-control form-control-sm" value="<?= $p['valor_promocao'] ?? '' ?>">
                                </div>
                                <div class="row mb-2 mt-2">
                                    <div class="col-6">
                                        <label class="form-label small">Início da Promoção (Opcional)</label>
                                        <input type="time" name="promo_hora_inicio" class="form-control form-control-sm" value="<?= $p['promo_hora_inicio'] ?? '' ?>">
                                    </div>
                                    <div class="col-6">
                                        <label class="form-label small">Fim da Promoção (Opcional)</label>
                                        <input type="time" name="promo_hora_fim" class="form-control form-control-sm" value="<?= $p['promo_hora_fim'] ?? '' ?>">
                                    </div>
                                </div>
                            </div>

                            <button type="submit" class="btn btn-success btn-sm w-100 fw-bold">Cadastrar
                                Produto</button>
                        </form>
                    </div>
                </div>
            </div>

            <div class="col-md-8">
                <div class="card shadow-sm border-0">
                    <!-- Adicionado a altura máxima e o scroll aqui -->
                    <div class="card-body p-0" style="max-height: 75vh; overflow-y: auto;">
                        <table class="table table-hover mb-0">
                            <!-- O thead com sticky-top faz o cabeçalho congelar ao rolar -->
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
                                        <td class="fw-bold"><?= $p['nome'] ?></td>
                                        <td><?= $p['categoria_nome'] ?></td>
                                        <td class="text-success fw-bold">R$ <?= number_format($p['preco'], 2, ',', '.') ?></td>
                                        <td>
                                            <a href="<?= BASE_URL ?>/cardapio/statusProduto/<?= $p['id'] ?>" class="text-decoration-none">
                                                <span class="badge bg-<?= $p['disponivel'] ? 'success' : 'warning text-dark' ?>">
                                                    <?= $p['disponivel'] ? 'Disponível' : 'Esgotado' ?>
                                                </span>
                                            </a>
                                        </td>
                                        <td class="text-end">
                                            <!-- Botão Editar adicionado aqui -->
                                            <button class="btn btn-sm btn-outline-primary" data-bs-toggle="modal" data-bs-target="#modalEditar<?= $p['id'] ?>">Editar</button>

                                            <button class="btn btn-sm btn-outline-info" data-bs-toggle="modal" data-bs-target="#modalVariacao<?= $p['id'] ?>">Variações</button>

                                            <a href="<?= BASE_URL ?>/cardapio/excluirProduto/<?= $p['id'] ?>" class="btn btn-sm btn-outline-danger" onclick="return confirm('Excluir este produto?');">Excluir</a>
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
                            <div class="mb-3">
                                <label class="form-label">Pertence a (Opcional)</label>
                                <select name="categoria_pai_id" class="form-select">
                                    <option value="">Nenhuma (Categoria Principal)</option>
                                    <?php foreach ($categoriasPais as $cp): ?>
                                        <option value="<?= $cp['id'] ?>"><?= $cp['nome'] ?></option>
                                    <?php endforeach; ?>
                                </select>
                            </div>
                            <button type="submit" class="btn btn-primary w-100 fw-bold">Cadastrar</button>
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
                                            <?php if ($c['categoria_pai_id']): ?>
                                                <i class="bi bi-arrow-return-right text-muted ms-3"></i>
                                                <?= $c['nome'] ?>
                                            <?php else: ?>
                                                <?= $c['nome'] ?>
                                            <?php endif; ?>
                                        </td>
                                        <td>
                                            <?php if ($c['pai_nome']): ?>
                                                <span class="badge bg-secondary">Filha de: <?= $c['pai_nome'] ?></span>
                                            <?php else: ?>
                                                <span class="badge bg-dark">Principal</span>
                                            <?php endif; ?>
                                        </td>
                                        <td class="text-end">
                                            <button class="btn btn-sm btn-outline-primary" data-bs-toggle="modal" data-bs-target="#modalEditarCat<?= $c['id'] ?>">Editar</button>
                                            <a href="<?= BASE_URL ?>/cardapio/excluirCategoria/<?= $c['id'] ?>" class="btn btn-sm btn-outline-danger" onclick="return confirm('Excluir categoria?');">Excluir</a>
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

    <!-- ABA DE ADICIONAIS -->
    <div class="tab-pane fade" id="adicionais" role="tabpanel">
        <div class="row">

            <!-- Formulário de Novo Grupo -->
            <div class="col-md-4">
                <div class="card shadow-sm border-0 mb-3">
                    <div class="card-header bg-dark text-white fw-bold">Novo Grupo de Adicionais</div>
                    <div class="card-body">
                        <form action="<?= BASE_URL ?>/cardapio/salvarGrupo" method="POST">
                            <div class="mb-2">
                                <label class="form-label">Nome do Grupo</label>
                                <input type="text" name="nome" class="form-control form-control-sm" placeholder="Ex: Sabores da Pizza" required>
                            </div>
                            <div class="row mb-2">
                                <div class="col-6">
                                    <label class="form-label">Mín. Escolhas</label>
                                    <input type="number" name="min_escolhas" class="form-control form-control-sm" value="0" required>
                                </div>
                                <div class="col-6">
                                    <label class="form-label">Máx. Escolhas</label>
                                    <input type="number" name="max_escolhas" class="form-control form-control-sm" value="1" required>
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

                <!-- Formulário de Novo Item -->
                <div class="card shadow-sm border-0">
                    <div class="card-header bg-success text-white fw-bold">Adicionar Item ao Grupo</div>
                    <div class="card-body">
                        <form action="<?= BASE_URL ?>/cardapio/salvarItemComplemento" method="POST">
                            <div class="mb-2">
                                <label class="form-label">Grupo</label>
                                <select name="grupo_id" class="form-select form-select-sm" required>
                                    <option value="">Selecione...</option>
                                    <?php foreach ($grupos_complementos as $g): ?>
                                        <option value="<?= $g['id'] ?>"><?= $g['nome'] ?></option>
                                    <?php endforeach; ?>
                                </select>
                            </div>
                            <div class="mb-2">
                                <label class="form-label">Nome do Item</label>
                                <input type="text" name="nome" class="form-control form-control-sm" placeholder="Ex: Bacon" required>
                            </div>
                            <div class="mb-3">
                                <label class="form-label">Preço Adicional (R$)</label>
                                <input type="text" name="preco" class="form-control form-control-sm" placeholder="Ex: 5.00" required>
                            </div>
                            <button type="submit" class="btn btn-success w-100 fw-bold btn-sm">Adicionar Item</button>
                        </form>
                    </div>
                </div>
            </div>

            <!-- Lista de Grupos Cadastrados -->
            <div class="col-md-8">
                <?php foreach ($grupos_complementos as $grupo): ?>
                    <div class="card shadow-sm border-0 mb-3">
                        <div class="card-header bg-light d-flex justify-content-between align-items-center">
                            <div>
                                <strong><?= $grupo['nome'] ?></strong>
                                <span class="badge bg-secondary ms-2">Escolha: <?= $grupo['min'] ?> a <?= $grupo['max'] ?></span>
                                <span class="badge bg-info text-dark ms-1"><?= ucfirst($grupo['regra'] ?? 'soma') ?></span>
                            </div>
                            <div>
                                <button class="btn btn-sm btn-outline-primary" data-bs-toggle="modal" data-bs-target="#modalEditarGrupo<?= $grupo['id'] ?>">Editar</button>
                                <a href="<?= BASE_URL ?>/cardapio/excluirGrupo/<?= $grupo['id'] ?>" class="btn btn-sm btn-outline-danger" onclick="return confirm('Excluir este grupo?');">Excluir</a>
                            </div>
                        </div>
                        <div class="card-body p-0">
                            <table class="table table-sm mb-0">
                                <tbody>
                                    <?php foreach ($grupo['itens'] as $item): ?>
                                        <tr>
                                            <td class="ps-3"><?= $item['nome'] ?></td>
                                            <td class="text-end text-success fw-bold">R$ <?= number_format($item['preco'], 2, ',', '.') ?></td>
                                            <td class="text-end pe-3" style="width: 120px;">
                                                <button class="btn btn-sm text-primary p-0 me-2" data-bs-toggle="modal" data-bs-target="#modalEditarItem<?= $item['id'] ?>"><i class="bi bi-pencil"></i></button>
                                                <a href="<?= BASE_URL ?>/cardapio/excluirItemComplemento/<?= $item['id'] ?>" class="btn btn-sm text-danger p-0" onclick="return confirm('Excluir este item?');"><i class="bi bi-trash"></i></a>
                                            </td>
                                        </tr>
                                    <?php endforeach; ?>
                                </tbody>
                            </table>
                        </div>
                    </div>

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
                                            <div class="col-6"><label class="form-label">Mín.</label><input type="number" name="min_escolhas" class="form-control" value="<?= $grupo['min'] ?>" required></div>
                                            <div class="col-6"><label class="form-label">Máx.</label><input type="number" name="max_escolhas" class="form-control" value="<?= $grupo['max'] ?>" required></div>
                                        </div>
                                        <div class="mb-2">
                                            <label class="form-label">Regra de Preço</label>
                                            <select name="regra_calculo" class="form-select">
                                                <option value="soma" <?= ($grupo['regra'] ?? '') == 'soma' ? 'selected' : '' ?>>Somar Valores</option>
                                                <option value="maior_valor" <?= ($grupo['regra'] ?? '') == 'maior_valor' ? 'selected' : '' ?>>Maior Valor</option>
                                                <option value="media" <?= ($grupo['regra'] ?? '') == 'media' ? 'selected' : '' ?>>Média</option>
                                            </select>
                                        </div>
                                        <div class="form-check form-switch">
                                            <input class="form-check-input" type="checkbox" name="obrigatorio" <?= $grupo['obrigatorio'] ? 'checked' : '' ?>>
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
                                            <div class="mb-2"><label class="form-label">Nome</label><input type="text" name="nome" class="form-control" value="<?= $item['nome'] ?>" required></div>
                                            <div class="mb-2"><label class="form-label">Preço (R$)</label><input type="text" name="preco" class="form-control" value="<?= number_format($item['preco'], 2, '.', '') ?>" required></div>
                                        </div>
                                        <div class="modal-footer"><button type="submit" class="btn btn-primary">Salvar</button></div>
                                    </form>
                                </div>
                            </div>
                        </div>
                    <?php endforeach; ?>
                <?php endforeach; ?>
            </div>
        </div>
    </div>
</div>

<?php foreach ($produtos as $p): ?>
    <div class="modal fade" id="modalVariacao<?= $p['id'] ?>" tabindex="-1">
        <div class="modal-dialog">
            <div class="modal-content">
                <div class="modal-header bg-dark text-white">
                    <h5 class="modal-title">Variações:
                        <?= $p['nome'] ?>
                    </h5>
                    <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>
                </div>
                <div class="modal-body">
                    <!-- Formulário AJAX -->
                    <form class="form-add-variacao" data-produto-id="<?= $p['id'] ?>">
                        <input type="hidden" name="produto_id" value="<?= $p['id'] ?>">
                        <div class="row g-2 mb-2">
                            <div class="col-5"><input type="text" name="nome" class="form-control form-control-sm input-nome" placeholder="Ex: Long Neck" required></div>
                            <div class="col-4"><input type="text" name="preco" class="form-control form-control-sm input-preco" placeholder="Preço" required></div>
                            <div class="col-3"><button type="submit" class="btn btn-primary btn-sm w-100">+</button></div>
                        </div>
                        <div class="row g-2 mb-3">
                            <div class="col-6">
                                <div class="form-check form-switch mt-1">
                                    <input class="form-check-input" type="checkbox" name="controla_estoque_var" id="chk-var-<?= $p['id'] ?>" onchange="document.getElementById('inp-var-<?= $p['id'] ?>').disabled = !this.checked">
                                    <label class="form-check-label small" for="chk-var-<?= $p['id'] ?>">Controlar Estoque</label>
                                </div>
                            </div>
                            <div class="col-6">
                                <input type="number" name="estoque_var" id="inp-var-<?= $p['id'] ?>" class="form-control form-control-sm" placeholder="Qtd" disabled>
                            </div>
                        </div>
                    </form>

                    <hr>
                    <h6 class="text-muted mb-2">Variações Cadastradas:</h6>
                    <ul class="list-group list-group-flush" id="lista-var-<?= $p['id'] ?>">
                        <?php if (empty($p['variacoes'])): ?>
                            <li class="list-group-item text-muted text-center small py-2 lista-vazia">Nenhuma variação
                                cadastrada.</li>
                        <?php else: ?>
                            <?php foreach ($p['variacoes'] as $v): ?>
                                <li class="list-group-item d-flex justify-content-between align-items-center py-1">
                                    <span>
                                        <?= $v['nome'] ?>
                                    </span>
                                    <span class="text-success fw-bold">R$
                                        <?= number_format($v['preco'], 2, ',', '.') ?>
                                    </span>
                                </li>
                            <?php endforeach; ?>
                        <?php endif; ?>
                    </ul>
                </div>
            </div>
        </div>
    </div>
<?php endforeach; ?>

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
                                <small class="text-muted d-block mt-1">Imagem atual: <img src="<?= str_starts_with($p['imagem_url'], 'http') ? $p['imagem_url'] : BASE_URL . $p['imagem_url'] ?>" height="30" class="rounded"></small>
                            <?php endif; ?>
                        </div>

                        <div class="mb-2">
                            <label class="form-label fw-bold text-primary">Grupos de Adicionais Vinculados</label>
                            <div class="border rounded p-2 bg-light" style="max-height: 120px; overflow-y: auto;">
                                <?php
                                // Precisamos buscar na view quais grupos o produto tem. 
                                // Como é um teste rápido, vamos listar todos e marcar se estiver no banco.
                                $db = \Core\Database::getInstance();
                                $stmtVinculo = $db->prepare("SELECT grupo_complemento_id FROM produto_grupos_complementos WHERE produto_id = :id");

                                foreach ($grupos_complementos as $grupo):
                                    $stmtVinculo->execute(['id' => $p['id']]);
                                    $vinculados = $stmtVinculo->fetchAll(\PDO::FETCH_COLUMN);
                                    $isChecked = in_array($grupo['id'], $vinculados) ? 'checked' : '';
                                ?>
                                    <div class="form-check">
                                        <input class="form-check-input" type="checkbox" name="grupos_vinculados[]" value="<?= $grupo['id'] ?>" id="grupo-<?= $p['id'] ?>-<?= $grupo['id'] ?>" <?= $isChecked ?>>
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

                        <!-- Div de estoque que aparece se controla_estoque for true -->
                        <div class="mt-2 p-2 bg-light border rounded" id="edit-div-estoque-<?= $p['id'] ?>"
                            style="display: <?= $p['controla_estoque'] ? 'block' : 'none' ?>;">
                            <label class="form-label text-primary fw-bold mb-1">Estoque Atual</label>
                            <input type="number" step="1" name="estoque_atual" id="edit-input-estoque-<?= $p['id'] ?>"
                                class="form-control form-control-sm" value="<?= $p['estoque_atual'] ?>"
                                <?= $p['controla_estoque'] ? '' : 'disabled' ?>>
                        </div>

                        <!-- Controle de promoções/descontos -->
                        <div class="form-check form-switch mb-2 mt-3">
                            <input class="form-check-input" type="checkbox" name="em_promocao" id="chk_promo_<?= $p['id'] ?? '' ?>" <?= (isset($p['em_promocao']) && $p['em_promocao']) ? 'checked' : '' ?> onchange="togglePromo('<?= $p['id'] ?? '' ?>')">
                            <label class="form-check-label small fw-bold text-danger" for="chk_promo_<?= $p['id'] ?? '' ?>">Produto em Promoção</label>
                        </div>

                        <div class="row mb-2" id="div_promo_<?= $p['id'] ?? '' ?>" style="display: <?= (isset($p['em_promocao']) && $p['em_promocao']) ? 'flex' : 'none' ?>;">
                            <div class="col-6">
                                <label class="form-label">Tipo</label>
                                <select name="tipo_promocao" class="form-select form-select-sm">
                                    <option value="porcentagem" <?= (isset($p['tipo_promocao']) && $p['tipo_promocao'] == 'porcentagem') ? 'selected' : '' ?>>Porcentagem (%)</option>
                                    <option value="valor_fixo" <?= (isset($p['tipo_promocao']) && $p['tipo_promocao'] == 'valor_fixo') ? 'selected' : '' ?>>Valor Fixo (R$)</option>
                                </select>
                            </div>
                            <div class="col-6">
                                <label class="form-label">Valor Promocional</label>
                                <input type="text" name="valor_promocao" class="form-control form-control-sm" value="<?= $p['valor_promocao'] ?? '' ?>">
                            </div>
                            <div class="row mb-2 mt-2">
                                <div class="col-6">
                                    <label class="form-label small">Início da Promoção (Opcional)</label>
                                    <input type="time" name="promo_hora_inicio" class="form-control form-control-sm" value="<?= $p['promo_hora_inicio'] ?? '' ?>">
                                </div>
                                <div class="col-6">
                                    <label class="form-label small">Fim da Promoção (Opcional)</label>
                                    <input type="time" name="promo_hora_fim" class="form-control form-control-sm" value="<?= $p['promo_hora_fim'] ?? '' ?>">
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
<?php endforeach; ?>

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

<script>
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
            input.value = ''; // Limpa o estoque
        }
    }
</script>

<script>
    // --- SCRIPT 2: Lógica do Modal de Variações via AJAX (O que você acabou de criar) ---
    document.addEventListener("DOMContentLoaded", function() {
        const formsVariacoes = document.querySelectorAll('.form-add-variacao');

        formsVariacoes.forEach(form => {
            form.addEventListener('submit', function(e) {
                e.preventDefault(); // Impede o recarregamento da página

                const produtoId = this.dataset.produtoId;
                const formData = new FormData(this);
                const btnSubmit = this.querySelector('button[type="submit"]');

                // Desabilita o botão enquanto salva
                btnSubmit.disabled = true;
                btnSubmit.innerText = '...';

                fetch('<?= BASE_URL ?>/cardapio/salvarVariacao', {
                        method: 'POST',
                        headers: {
                            'X-Requested-With': 'XMLHttpRequest' // Avisa o PHP que é AJAX
                        },
                        body: formData
                    })
                    .then(res => res.json())
                    .then(data => {
                        if (data.success) {
                            // 1. Limpa os campos do formulário para o próximo cadastro
                            this.querySelector('.input-nome').value = '';
                            this.querySelector('.input-preco').value = '';

                            // 2. Adiciona o item na lista visualmente
                            const lista = document.getElementById('lista-var-' + produtoId);

                            // Remove o "Nenhuma variação cadastrada" se existir
                            const vazia = lista.querySelector('.lista-vazia');
                            if (vazia) vazia.remove();

                            const precoFormatado = parseFloat(data.preco).toFixed(2).replace('.', ',');

                            lista.innerHTML += `
                            <li class="list-group-item d-flex justify-content-between align-items-center py-1">
                                <span>${data.nome}</span>
                                <span class="text-success fw-bold">R$ ${precoFormatado}</span>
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
                        // Devolve o botão ao normal
                        btnSubmit.disabled = false;
                        btnSubmit.innerText = '+';
                    });
            });
        });
    });
</script>

<script>
    document.addEventListener("DOMContentLoaded", function() {
        // Pega o parâmetro 'tab' da URL
        const urlParams = new URLSearchParams(window.location.search);
        const tabName = urlParams.get('tab');

        if (tabName) {
            // Encontra o botão da aba e simula o clique para ativá-la
            const tabButton = document.getElementById(tabName + '-tab');
            if (tabButton) {
                const tab = new bootstrap.Tab(tabButton);
                tab.show();
            }
        }
    });
</script>

<script>
    function togglePromo(id) {
        const chk = document.getElementById('chk_promo_' + id);
        const div = document.getElementById('div_promo_' + id);
        div.style.display = chk.checked ? 'flex' : 'none';
    }
</script>


<?php require_once __DIR__ . '/../layouts/footer.php'; ?>