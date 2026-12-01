<!DOCTYPE html>
<html lang="pt-BR">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Comanda Digital</title>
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
            <span class="navbar-brand mb-0 h1"><i class="bi bi-journal-check"></i> Comanda Digital</span>
            <span class="text-white">Garçom: Admin</span>
        </div>
    </nav>
    <main class="container"></main>