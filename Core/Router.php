<?php
namespace Core;

class Router {
    public function run() {
        // Pega a URL e remove barras extras no final
        $url = isset($_GET['url']) ? rtrim($_GET['url'], '/') : '';
        
        // Se a URL estiver vazia, define a rota padrão (MesaController -> index)
        if (empty($url)) {
            $url = ['mesas', 'index'];
        } else {
            $url = explode('/', $url);
        }
        
        $controllerName = ucfirst($url[0]) . 'Controller';
        $methodName = isset($url[1]) ? $url[1] : 'index';

        $controllerClass = "App\\Controllers\\" . $controllerName;

        if (class_exists($controllerClass)) {
            $controller = new $controllerClass();
            if (method_exists($controller, $methodName)) {
                $params = array_slice($url, 2);
                call_user_func_array([$controller, $methodName], $params);
            } else {
                http_response_code(404);
                echo "Método <b>{$methodName}</b> não encontrado.";
            }
        } else {
            http_response_code(404);
            echo "Página não encontrada (Controller <b>{$controllerName}</b> inexistente).";
        }
    }
}