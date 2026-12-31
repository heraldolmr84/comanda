<?php
$estabAtual = \App\Models\Estabelecimento::getAtual();
$logoEstab = $estabAtual['logo_url'] ?? null;
$nomeEstab = $estabAtual['nome'] ?? 'Comanda Digital';
?>

<!DOCTYPE html>
<html lang="pt-BR">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <link rel="icon" type="image/svg+xml" href="<?= BASE_URL ?>/assets/img/logo-icon.svg">
    <title><?= htmlspecialchars($nomeEstab) ?> - Comanda Digital</title>
    <link rel="stylesheet" href="<?= BASE_URL ?>/assets/css/bootstrap.min.css">
    <link rel="stylesheet" href="<?= BASE_URL ?>/assets/font/bootstrap-icons.css">
    <!-- Caminho corrigido com a BASE_URL -->
    <link rel="stylesheet" href="<?= BASE_URL ?>/css/style.css">

    <!-- Passa a URL base do PHP para o JavaScript -->
    <script>
        const BASE_URL = '<?= BASE_URL ?>';
    </script>
</head>

<body class="bg-light">
    <nav class="navbar navbar-dark bg-dark mb-4 shadow-sm">
        <div class="container-fluid">
            <a class="navbar-brand mb-0 h1 d-flex align-items-center" href="<?= BASE_URL ?>/">
                <?php if ($logoEstab): ?>
                    <img src="<?= str_starts_with($logoEstab, 'http') ? $logoEstab : BASE_URL . $logoEstab ?>"
                        alt="<?= htmlspecialchars($nomeEstab) ?>" height="34" class="me-2 rounded">
                <?php else: ?>
                    <img src="<?= BASE_URL ?>/assets/img/logo-icon.svg" alt="Comanda Digital" height="34" class="me-2">
                <?php endif; ?>
                <span>
                    <?= htmlspecialchars($nomeEstab) ?>
                </span>
            </a>
            <div class="d-flex align-items-center">
                <span class="text-white me-3">
                    <i class="bi bi-person-circle"></i>
                    <?= $_SESSION['usuario_nome'] ?? 'Visitante' ?>
                    (
                    <?= ucfirst($_SESSION['usuario_perfil'] ?? '') ?>)
                </span>
                <a href="<?= BASE_URL ?>/auth/sair" class="btn btn-sm btn-outline-danger">Sair</a>
            </div>
        </div>
    </nav>
    <main class="container-fluid px-4">