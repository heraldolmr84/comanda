<?php
$estabLogin = null;
try {
    $db = \Core\Database::getInstance();
    $stmt = $db->query("SELECT nome, logo_url FROM estabelecimentos WHERE id = 1 AND excluido_em IS NULL");
    $estabLogin = $stmt->fetch();
} catch (\Exception $e) {
}
$logoLogin = $estabLogin['logo_url'] ?? null;
$nomeLogin = $estabLogin['nome'] ?? 'Comanda Digital';
?>

<!DOCTYPE html>
<html lang="pt-BR">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Login -
        <?= htmlspecialchars($nomeLogin) ?>
    </title>
    <link href="<?= BASE_URL ?>/assets/css/bootstrap.min.css" rel="stylesheet">
</head>

<body class="bg-dark d-flex align-items-center" style="height: 100vh;">
    <div class="container">
        <div class="row justify-content-center">
            <div class="col-md-4">
                <div class="card shadow border-0 rounded-4">
                    <div class="card-body p-5">

                        <div class="text-center mb-4">
                            <?php if ($logoLogin): ?>
                                <img src="<?= str_starts_with($logoLogin, 'http') ? $logoLogin : BASE_URL . $logoLogin ?>"
                                    alt="<?= htmlspecialchars($nomeLogin) ?>" class="mb-3 rounded"
                                    style="max-height: 90px; max-width: 100%;">
                                <h3 class="fw-bold mb-1">
                                    <?= htmlspecialchars($nomeLogin) ?>
                                </h3>
                            <?php else: ?>
                                <img src="<?= BASE_URL ?>/assets/img/logo-icon.svg" alt="Comanda Digital" width="72"
                                    height="72" class="mb-3 shadow-sm rounded-4">
                                <h3 class="fw-bold mb-1">Comanda Digital</h3>
                                <p class="text-muted mb-0">Gestão inteligente para bares e restaurantes</p>
                            <?php endif; ?>
                            <p class="text-muted mb-0">Faça login para continuar</p>
                        </div>

                        <?php if (isset($erro)): ?>
                            <div class="alert alert-danger"><?= $erro ?></div>
                        <?php endif; ?>

                        <form action="<?= BASE_URL ?>/auth/logar" method="POST">
                            <div class="mb-3">
                                <label class="form-label">E-mail</label>
                                <input type="email" name="email" class="form-control form-control-lg" required>
                            </div>
                            <div class="mb-4">
                                <label class="form-label">Senha</label>
                                <input type="password" name="senha" class="form-control form-control-lg" required>
                            </div>
                            <button type="submit" class="btn btn-success btn-lg w-100 fw-bold">Entrar no
                                Sistema</button>
                        </form>
                    </div>
                </div>
            </div>
        </div>
    </div>
</body>

</html>