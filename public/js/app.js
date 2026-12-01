function abrirComanda(mesaId, numeroMesa, isOcupada) {
    if (isOcupada) {
        // Se a mesa já estiver ocupada, futuramente redirecionaremos para a tela de pedidos
        window.location.href = `${BASE_URL}/comandas/lancar/${mesaId}`;
        return;
    }

    if (confirm(`Deseja abrir uma nova comanda para a Mesa ${numeroMesa}?`)) {
        // Muda o cursor para "carregando"
        document.body.style.cursor = 'wait';

        fetch(`${BASE_URL}/api/abrirComanda/${mesaId}`, {
            method: 'POST',
            headers: {
                'Accept': 'application/json'
            }
        })
            .then(response => response.json())
            .then(data => {
                document.body.style.cursor = 'default';

                if (data.success) {
                    // Se deu certo, recarrega a página para mostrar o novo status
                    window.location.reload();
                } else {
                    alert('Aviso: ' + data.erro);
                }
            })
            .catch(error => {
                document.body.style.cursor = 'default';
                alert('Erro de comunicação com o servidor. Verifique o console.');
                console.error('Erro:', error);
            });
    }
}