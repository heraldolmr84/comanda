<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="container-fluid px-4">
    <div class="d-flex justify-content-between align-items-center mb-4">
        <div>
            <h2 class="fw-bold text-white bg-dark p-2 rounded d-inline-block"><i class="bi bi-fire"></i> KDS - <?= ucfirst($setorAtual) ?></h2>
            </h2>
            <div class="btn-group ms-3">
                <a href="<?= BASE_URL ?>/cozinha/index/cozinha"
                    class="btn btn-outline-dark <?= $setorAtual == 'cozinha' ? 'active' : '' ?>">Cozinha</a>
                <a href="<?= BASE_URL ?>/cozinha/index/bar"
                    class="btn btn-outline-dark <?= $setorAtual == 'bar' ? 'active' : '' ?>">Bar</a>
            </div>
        </div>
        <a href="<?= BASE_URL ?>/" class="btn btn-outline-light border-dark text-dark">Voltar ao Salão</a>
    </div>

    <div class="row">
        <!-- COLUNA: PENDENTES -->
        <div class="col-md-4">
            <div class="card bg-danger text-white mb-3 border-0">
                <div class="card-header fw-bold text-uppercase">Pedidos Pendentes</div>
            </div>
            <div id="coluna-pendente" class="kanban-col"></div>
        </div>

        <!-- COLUNA: EM PREPARO -->
        <div class="col-md-4">
            <div class="card bg-warning text-dark mb-3 border-0">
                <div class="card-header fw-bold text-uppercase">Em Preparo</div>
            </div>
            <div id="coluna-preparo" class="kanban-col"></div>
        </div>

        <!-- COLUNA: PRONTOS -->
        <div class="col-md-4">
            <div class="card bg-success text-white mb-3 border-0">
                <div class="card-header fw-bold text-uppercase">Prontos para Entregar</div>
            </div>
            <div id="coluna-pronto" class="kanban-col"></div>
        </div>
    </div>
</div>



<style>
    .kanban-col {
        min-height: 70vh;
        background-color: #f4f5f7;
        padding: 10px;
        border-radius: 8px;
    }

    .card-pedido {
        border-left: 5px solid #333;
        margin-bottom: 10px;
        transition: transform 0.2s;
    }

    .card-pedido:hover {
        transform: scale(1.02);
    }
</style>

<script>
    // Pega os itens do PHP e transforma em JSON
    const itensIniciais = <?= json_encode($itens ?? []) ?>;

    function renderizarPainel() {
        const pendentes = document.getElementById('coluna-pendente');
        const preparo = document.getElementById('coluna-preparo');
        const prontos = document.getElementById('coluna-pronto');

        pendentes.innerHTML = '';
        preparo.innerHTML = '';
        prontos.innerHTML = '';

        itensIniciais.forEach(item => {
            // O tempo já vem calculado do banco de dados
            let diffMins = Math.floor(item.minutos_espera) || 0;
            let bordaCor = diffMins > 15 ? '#dc3545' : '#333';

            let html = `
                <div class="card shadow-sm card-pedido" style="border-left-color: ${bordaCor}">
                    <div class="card-body p-3">
                        <div class="d-flex justify-content-between">
                            <h5 class="fw-bold mb-1">${item.quantidade}x ${item.nome_snapshot}</h5>
                            <span class="badge bg-dark">Mesa ${item.mesa_numero || '?'}</span>
                        </div>
                        <small class="text-muted d-block mb-2">Comanda #${item.comanda_numero} | Há ${diffMins} min</small>
            `;

            if (item.observacao) {
                html += `<div class="alert alert-warning p-1 small mb-2"><i class="bi bi-exclamation-circle"></i> Obs: ${item.observacao}</div>`;
            }

            if (item.status === 'pendente') {
                html += `<button class="btn btn-warning btn-sm w-100 fw-bold" onclick="mudarStatus(${item.id}, 'em_preparo', this)">Iniciar Preparo</button>`;
                pendentes.innerHTML += html + '</div></div>';
            } else if (item.status === 'em_preparo') {
                html += `<button class="btn btn-success btn-sm w-100 fw-bold" onclick="mudarStatus(${item.id}, 'pronto', this)">Marcar como Pronto</button>`;
                preparo.innerHTML += html + '</div></div>';
            } else if (item.status === 'pronto') {
                html += `<button class="btn btn-primary btn-sm w-100 fw-bold" onclick="mudarStatus(${item.id}, 'entregue', this)">Entregue ao Cliente</button>`;
                prontos.innerHTML += html + '</div></div>';
            }
        });

        if (pendentes.innerHTML === '') pendentes.innerHTML = '<p class="text-center text-muted mt-4">Nenhum pedido novo.</p>';
        if (preparo.innerHTML === '') preparo.innerHTML = '<p class="text-center text-muted mt-4">Nada em preparo.</p>';
        if (prontos.innerHTML === '') prontos.innerHTML = '<p class="text-center text-muted mt-4">Nenhum item pronto.</p>';
    }

    function mudarStatus(itemId, novoStatus, btnElement) {
        btnElement.innerText = 'Processando...';
        btnElement.disabled = true;

        fetch(`${BASE_URL}/api/mudarStatusItem`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json'
                },
                body: JSON.stringify({
                    item_id: itemId,
                    novo_status: novoStatus
                })
            })
            .then(res => res.json())
            .then(data => {
                if (data.success) {
                    const item = itensIniciais.find(i => i.id === itemId);
                    if (item) item.status = novoStatus;
                    renderizarPainel();
                } else {
                    alert('Erro: ' + data.erro);
                    btnElement.innerText = 'Tentar Novamente';
                    btnElement.disabled = false;
                }
            })
            .catch(err => {
                alert('Erro de comunicação.');
                btnElement.innerText = 'Tentar Novamente';
                btnElement.disabled = false;
            });
    }

    // Roda ao carregar a tela e atualiza a cada 30 segundos
    document.addEventListener("DOMContentLoaded", () => {
        renderizarPainel();
        setInterval(() => {
            window.location.reload();
        }, 30000);
    });
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>