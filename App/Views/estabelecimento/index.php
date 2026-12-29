<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="row justify-content-center">
    <div class="col-md-10 col-lg-8">
        <div class="d-flex justify-content-between align-items-center mb-4">
            <h2 class="fw-bold"><i class="bi bi-shop"></i> Configurações do Estabelecimento</h2>
            <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary btn-sm">Voltar ao Salão</a>
        </div>

        <?php if (isset($_GET['msg']) && $_GET['msg'] === 'sucesso'): ?>
            <div class="alert alert-success alert-dismissible fade show">
                <i class="bi bi-check-circle-fill"></i> Configurações salvas com sucesso!
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        <?php elseif (isset($_GET['msg']) && $_GET['msg'] === 'logo_removido'): ?>
            <div class="alert alert-info alert-dismissible fade show">
                Logotipo removido.
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        <?php elseif (isset($_GET['erro']) && $_GET['erro'] === 'nome_obrigatorio'): ?>
            <div class="alert alert-danger alert-dismissible fade show">
                O Nome Fantasia é obrigatório.
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        <?php endif; ?>

        <div class="card shadow border-0">
            <div class="card-header bg-dark text-white fw-bold">
                <i class="bi bi-gear"></i> Dados do Estabelecimento
            </div>
            <div class="card-body p-4">
                <form action="<?= BASE_URL ?>/estabelecimento/salvar" method="POST" enctype="multipart/form-data">

                    <div class="row">
                        <div class="col-md-8 mb-3">
                            <label class="form-label fw-bold">Nome Fantasia *</label>
                            <input type="text" name="nome" class="form-control" value="<?= htmlspecialchars($estabelecimento['nome'] ?? '') ?>" required>
                            <small class="text-muted">Como o cliente conhece o estabelecimento.</small>
                        </div>
                        <div class="col-md-4 mb-3">
                            <label class="form-label fw-bold">CNPJ</label>
                            <input type="text" name="cnpj" id="cnpj" class="form-control" value="<?= htmlspecialchars($estabelecimento['cnpj'] ?? '') ?>" placeholder="00.000.000/0000-00">
                        </div>
                    </div>

                    <div class="row">
                        <div class="col-md-8 mb-3">
                            <label class="form-label fw-bold">Razão Social</label>
                            <input type="text" name="razao_social" class="form-control" value="<?= htmlspecialchars($estabelecimento['razao_social'] ?? '') ?>">
                        </div>
                        <div class="col-md-4 mb-3">
                            <label class="form-label fw-bold">Inscrição Estadual</label>
                            <input type="text" name="inscricao_estadual" class="form-control" value="<?= htmlspecialchars($estabelecimento['inscricao_estadual'] ?? '') ?>">
                        </div>
                    </div>

                    <div class="row">
                        <div class="col-md-6 mb-3">
                            <label class="form-label fw-bold">Telefone / WhatsApp</label>
                            <input type="text" name="telefone" id="telefone" class="form-control" value="<?= htmlspecialchars($estabelecimento['telefone'] ?? '') ?>" placeholder="(00) 00000-0000">
                        </div>
                        <div class="col-md-6 mb-3">
                            <label class="form-label fw-bold">E-mail</label>
                            <input type="email" name="email" class="form-control" value="<?= htmlspecialchars($estabelecimento['email'] ?? '') ?>">
                        </div>
                    </div>

                    <div class="mb-3">
                        <label class="form-label fw-bold">Endereço</label>
                        <textarea name="endereco" class="form-control" rows="2"><?= htmlspecialchars($estabelecimento['endereco'] ?? '') ?></textarea>
                    </div>

                    <hr class="my-4">

                    <div class="row align-items-center mb-4">
                        <div class="col-md-8">
                            <label class="form-label fw-bold">Logotipo do Estabelecimento</label>
                            <input type="file" name="logo" class="form-control" accept="image/*">
                            <small class="text-muted d-block mt-1">
                                PNG, JPG, SVG ou WEBP (máx. 3 MB). Recomendado: 200x200px, fundo transparente.
                            </small>
                        </div>
                        <div class="col-md-4 text-center">
                            <?php if (!empty($estabelecimento['logo_url'])): ?>
                                <img src="<?= str_starts_with($estabelecimento['logo_url'], 'http') ? $estabelecimento['logo_url'] : BASE_URL . $estabelecimento['logo_url'] ?>"
                                     alt="Logo" class="rounded border mb-2" style="max-height: 100px; max-width: 100%;">
                                <br>
                                <a href="<?= BASE_URL ?>/estabelecimento/removerLogo" class="btn btn-sm btn-outline-danger"
                                   onclick="return confirm('Remover o logotipo atual?');">
                                    Remover Logo
                                </a>
                            <?php else: ?>
                                <div class="text-muted border rounded p-3" style="background:#f8f9fa;">
                                    <i class="bi bi-image fs-1"></i><br>
                                    <small>Sem logotipo cadastrado</small>
                                </div>
                            <?php endif; ?>
                        </div>
                    </div>

                    <div class="d-grid gap-2 d-md-flex justify-content-md-end">
                        <button type="submit" class="btn btn-success btn-lg fw-bold px-4">
                            <i class="bi bi-check-circle"></i> Salvar Configurações
                        </button>
                    </div>
                </form>
            </div>
        </div>
    </div>
</div>

<script>
    // Máscara CNPJ
    document.getElementById('cnpj').addEventListener('input', function(e) {
        let v = e.target.value.replace(/\D/g, '').substring(0, 14);
        v = v.replace(/^(\d{2})(\d)/, '$1.$2');
        v = v.replace(/^(\d{2})\.(\d{3})(\d)/, '$1.$2.$3');
        v = v.replace(/\.(\d{3})(\d)/, '.$1/$2');
        v = v.replace(/(\d{4})(\d)/, '$1-$2');
        e.target.value = v;
    });

    // Máscara Telefone
    document.getElementById('telefone').addEventListener('input', function(e) {
        let v = e.target.value.replace(/\D/g, '').substring(0, 11);
        if (v.length <= 10) {
            v = v.replace(/^(\d{2})(\d)/, '($1) $2');
            v = v.replace(/(\d{4})(\d)/, '$1-$2');
        } else {
            v = v.replace(/^(\d{2})(\d)/, '($1) $2');
            v = v.replace(/(\d{5})(\d)/, '$1-$2');
        }
        e.target.value = v;
    });
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>