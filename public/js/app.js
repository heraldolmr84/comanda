function abrirComanda(mesaId, numeroMesa, isOcupada, statusAtual) {
    if (isOcupada) {
        // Se a mesa já estiver ocupada, vai direto para a comanda
        window.location.href = `${BASE_URL}/comandas/lancar/${mesaId}`;
        return;
    }

    // Se estiver reservada, avisa o garçom
    if (statusAtual === 'reservada') {
        if (!confirm(`A Mesa ${numeroMesa} está RESERVADA. Deseja ocupá-la agora para os clientes que chegaram?`)) {
            return;
        }
    } else {
        if (!confirm(`Deseja abrir uma nova comanda para a Mesa ${numeroMesa}?`)) {
            return;
        }
    }

    document.body.style.cursor = 'wait';

    // Chama a API para abrir a mesa
    fetch(`${BASE_URL}/api/abrirComanda/${mesaId}`, {
        method: 'POST',
        headers: { 'Accept': 'application/json' }
    })
        .then(response => response.json())
        .then(data => {
            document.body.style.cursor = 'default';

            if (data.success) {
                // Se deu tudo certo, redireciona para a tela de lançar pedidos
                window.location.href = `${BASE_URL}/comandas/lancar/${mesaId}`;
            } else {
                // AQUI É O PULO DO GATO:
                // Se a API bloquear (ex: "O caixa está FECHADO"), o erro cai aqui!
                alert('Aviso: ' + data.erro);
            }
        })
        .catch(error => {
            document.body.style.cursor = 'default';
            alert('Erro de comunicação com o servidor.');
            console.error(error);
        });
}

// Função para Reservar / Liberar Mesa
function alternarReserva(mesaId, event) {
    // Impede que o clique no botão abra a comanda da mesa
    event.stopPropagation();

    document.body.style.cursor = 'wait';

    fetch(`${BASE_URL}/api/alternarReserva/${mesaId}`, {
        method: 'POST',
        headers: { 'Accept': 'application/json' }
    })
        .then(response => response.json())
        .then(data => {
            document.body.style.cursor = 'default';
            if (data.success) {
                window.location.reload(); // Recarrega para atualizar a cor
            } else {
                alert('Erro: ' + data.erro);
            }
        })
        .catch(error => {
            document.body.style.cursor = 'default';
            alert('Erro de comunicação com o servidor.');
        });
}