<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="container-fluid px-4">
    <div class="d-flex justify-content-between align-items-center mb-4">
        <h2 class="fw-bold"><i class="bi bi-people-fill"></i> Equipe / Usuários</h2>
        <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary">Voltar ao Salão</a>
    </div>

    <?php if (isset($_GET['msg']) && $_GET['msg'] == 'sucesso'): ?>
        <div class="alert alert-success alert-dismissible fade show">
            Usuário cadastrado com sucesso!
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    <?php endif; ?>

    <?php if (isset($_GET['msg']) && $_GET['msg'] == 'editado'): ?>
        <div class="alert alert-info alert-dismissible fade show">
            Usuário atualizado com sucesso!
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    <?php endif; ?>

    <?php if (isset($_GET['erro'])): ?>
        <div class="alert alert-danger alert-dismissible fade show">
            <?php if ($_GET['erro'] === 'email_duplicado'): ?>
                Erro ao cadastrar: O e-mail já está em uso.
            <?php elseif ($_GET['erro'] === 'campos'): ?>
                Erro ao cadastrar: Preencha todos os campos obrigatórios.
            <?php else: ?>
                Erro ao cadastrar usuário. Tente novamente.
            <?php endif; ?>
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    <?php endif; ?>

    <div class="row">
        <!-- Formulário -->
        <div class="col-md-4">
            <div class="card shadow-sm border-0">
                <div class="card-header bg-dark text-white fw-bold">Novo Usuário</div>
                <div class="card-body">
                    <form action="<?= BASE_URL ?>/usuarios/salvar" method="POST">
                        <div class="mb-3">
                            <label class="form-label">Nome Completo</label>
                            <input type="text" name="nome" class="form-control" required>
                        </div>
                        <div class="mb-3">
                            <label class="form-label">E-mail</label>
                            <input type="email" name="email" class="form-control" required>
                        </div>
                        <div class="mb-3">
                            <label class="form-label">Senha de Acesso</label>
                            <input type="password" name="senha" class="form-control" required>
                        </div>
                        <div class="mb-3">
                            <label class="form-label">Perfil de Acesso</label>
                            <select name="perfil" class="form-select" required>
                                <option value="garcom">Garçom</option>
                                <option value="caixa">Caixa</option>
                                <option value="cozinha">Cozinha</option>
                                <option value="gerente">Gerente</option>
                                <option value="admin">Administrador</option>
                            </select>
                        </div>
                        <button type="submit" class="btn btn-primary w-100 fw-bold">Cadastrar</button>
                    </form>
                </div>
            </div>
        </div>

        <!-- Tabela -->
        <div class="col-md-8">
            <div class="card shadow-sm border-0">
                <div class="card-body p-0">
                    <table class="table table-hover mb-0">
                        <thead class="table-light">
                            <tr>
                                <th>Nome</th>
                                <th>E-mail</th>
                                <th>Perfil</th>
                                <th>Status</th>
                                <th class="text-end">Ações</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($usuarios as $user): ?>
                                <tr>
                                    <td class="fw-bold"><?= $user['nome'] ?></td>
                                    <td><?= $user['email'] ?></td>
                                    <td><span class="badge bg-secondary"><?= ucfirst($user['perfil']) ?></span></td>
                                    <td>
                                        <span class="badge bg-<?= $user['ativo'] ? 'success' : 'danger' ?>">
                                            <?= $user['ativo'] ? 'Ativo' : 'Inativo' ?>
                                        </span>
                                    </td>
                                    <td class="text-end">
                                        <button class="btn btn-sm btn-outline-primary" data-bs-toggle="modal"
                                            data-bs-target="#modalEditarUser<?= $user['id'] ?>">Editar</button>
                                        <a href="<?= BASE_URL ?>/usuarios/status/<?= $user['id'] ?>"
                                            class="btn btn-sm btn-outline-<?= $user['ativo'] ? 'danger' : 'success' ?>">
                                            <?= $user['ativo'] ? 'Inativar' : 'Reativar' ?>
                                        </a>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    </div>

    <?php foreach ($usuarios as $user): ?>
        <!-- Modal de Edição de Usuário -->
        <div class="modal fade" id="modalEditarUser<?= $user['id'] ?>" tabindex="-1">
            <div class="modal-dialog">
                <div class="modal-content">
                    <div class="modal-header bg-primary text-white">
                        <h5 class="modal-title"><i class="bi bi-person-gear"></i> Editar Usuário</h5>
                        <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>
                    </div>
                    <form action="<?= BASE_URL ?>/usuarios/editar" method="POST">
                        <input type="hidden" name="id" value="<?= $user['id'] ?>">
                        <div class="modal-body">
                            <div class="mb-3">
                                <label class="form-label">Nome Completo</label>
                                <input type="text" name="nome" class="form-control" value="<?= $user['nome'] ?>" required>
                            </div>
                            <div class="mb-3">
                                <label class="form-label">E-mail</label>
                                <input type="email" name="email" class="form-control" value="<?= $user['email'] ?>" required>
                            </div>
                            <div class="mb-3">
                                <label class="form-label">Perfil de Acesso</label>
                                <select name="perfil" class="form-select" required>
                                    <option value="garcom" <?= $user['perfil'] == 'garcom' ? 'selected' : '' ?>>Garçom</option>
                                    <option value="caixa" <?= $user['perfil'] == 'caixa' ? 'selected' : '' ?>>Caixa</option>
                                    <option value="cozinha" <?= $user['perfil'] == 'cozinha' ? 'selected' : '' ?>>Cozinha</option>
                                    <option value="gerente" <?= $user['perfil'] == 'gerente' ? 'selected' : '' ?>>Gerente</option>
                                    <option value="admin" <?= $user['perfil'] == 'admin' ? 'selected' : '' ?>>Administrador
                                    </option>
                                </select>
                            </div>
                            <div class="mb-3 border-top pt-3">
                                <label class="form-label text-primary fw-bold">Nova Senha (Opcional)</label>
                                <input type="password" name="senha" class="form-control"
                                    placeholder="Deixe em branco para não alterar">
                                <small class="text-muted">Só preencha se quiser redefinir a senha deste funcionário.</small>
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
</div>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>