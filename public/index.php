<?php
date_default_timezone_set('America/Campo_Grande');
// ... (resto do código do index.php)
session_start();
// Define a URL base do projeto
define('BASE_URL', '/comanda');

define('APP_VERSION', '1.0.0');

// Exibe erros durante o desenvolvimento
ini_set('display_errors', 1);
error_reporting(E_ALL);

// Autoloader Otimizado
spl_autoload_register(function ($class) {
    // Transforma App\Controllers\MesasController em App/Controllers/MesasController.php
    $file = str_replace('\\', '/', $class) . '.php';

    // Caminho base do projeto (um nível acima da pasta public)
    $base_dir = __DIR__ . '/../';

    // Verifica se o arquivo existe na raiz do projeto
    if (file_exists($base_dir . $file)) {
        require $base_dir . $file;
    }
    // Se as pastas estiverem minúsculas (app/ em vez de App/)
    elseif (file_exists($base_dir . strtolower($file))) {
        require $base_dir . strtolower($file);
    }
});

// Inicia o Router
$router = new Core\Router();
$router->run();