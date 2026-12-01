<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<!-- Topo: Informações da Mesa -->
<div class="card shadow-sm mb-4 border-0">
    <div class="card-body d-flex justify-content-between align-items-center bg-white rounded">
        <div>
            <h3 class="fw-bold mb-0 text-dark">Mesa <?= $comanda['mesa_numero'] ?></h3>
            <span class="text-muted">Comanda #<?= $comanda['numero'] ?></span>
        </div>
        <div class="text-center">
            <h4 class="mb-0 text-success fw-bold" id="total-geral">R$ 0,00</h4>
            <small class="text-muted">Total Atual</small>
        </div>
        <div>
            <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary">Voltar</a>
            <button class="btn btn-outline-danger" onclick="cancelarComanda()">Cancelar</button>
            <a href="<?= BASE_URL ?>/comandas/pagar/<?= $comanda['id'] ?>"' class="btn btn-danger">Fechar Conta</a>
        </div>
    </div>
</div>

<div class="row">
    <!-- Coluna Esquerda: Cardápio -->
    <div class="col-md-7 mb-4">
        <div class="card shadow-sm border-0 h-100">
            <div class="card-header bg-dark text-white fw-bold">
                <i class="bi bi-menu-button-wide"></i> Cardápio
            </div>
            <div class="card-body p-0" style="max-height: 65vh; overflow-y: auto;">
                <?php
                $categoria_atual = '';
                foreach ($cardapio as $prod):
                    if ($categoria_atual != $prod['categoria']):
                        $categoria_atual = $prod['categoria'];
                        ?>
                                                <div class="bg-light p-2 border-bottom border-top">
                                                    <strong class="text-muted text-uppercase"
                                                        style="font-size: 0.85rem;"><?= $categoria_atual ?></strong>
                                                </div>
                                <?php endif; ?>

                                <div class="d-flex justify-content-between align-items-center p-3 border-bottom item-card"
                                    onclick="adicionarAoCarrinho(<?= $prod['id'] ?>, ' <?= addslashes($prod['nome']) ?>',
                <?= $prod['preco'] ?>)">
                    <div>
                        <span class="fw-bold text-dark"><?= $prod['nome'] ?></span>
                    </div>
                    <div class="text-success fw-bold">
                        R$ <?= number_format($prod['preco'], 2, ',', '.') ?>
                    </div>
            </div>
        <?php endforeach; ?>
    </div>
</div>
</div>

<!-- Coluna Direita: Carrinho / Comanda -->
<div class="col-md-5 mb-4">
    <div class="card shadow-sm border-0 h-100">
        <div class="card-header bg-success text-white fw-bold">
            <i class="bi bi-cart-check"></i> Itens Lançados
        </div>
        <div class="card-body p-0" style="max-height: 55vh; overflow-y: auto;">
            <ul class="list-group list-group-flush" id="lista-carrinho">
                <li class="list-group-item text-center text-muted py-5" id="carrinho-vazio">
                    Nenhum item adicionado ainda.
                </li>
            </ul>
        </div>
        <div class="card-footer bg-white p-3">
            <button class="btn btn-success w-100 fw-bold py-2" onclick="enviarPedido()">
                Enviar para Cozinha/Bar
            </button>
        </div>
    </div>
</div>
</div>

<style>
    .item-card {
        cursor: pointer;
        transition: background-color 0.2s;
    }

    .item-card:hover {
        background-color: #f8f9fa;
    }
</style>

<script>
    // Pega os itens que o PHP buscou do banco e transforma em JSON para o JS ler
    let carrinho = <?= isset($itensExistentes) ? json_encode($itensExistentes) : '[]' ?>;

    // Assim que a página carregar, atualiza a tela com os itens que já estavam na mesa
    document.addEventListener("DOMContentLoaded", function () {
        atualizarInterfaceCarrinho();
    });

    const COMANDA_ID = <?= $comanda['id'] ?>;

    function adicionarAoCarrinho(id, nome, preco) {
        let item = carrinho.find(i => i.id === id);
        if (item) {
            item.quantidade++;
        } else {
            carrinho.push({ id, nome, preco, quantidade: 1 });
        }
        atualizarInterfaceCarrinho();
    }

    function removerDoCarrinho(index) {
        carrinho.splice(index, 1);
        atualizarInterfaceCarrinho();
    }

    function atualizarInterfaceCarrinho() {
        const lista = document.getElementById('lista-carrinho');
        lista.innerHTML = '';

        let total = 0;

        if (carrinho.length === 0) {
            lista.innerHTML = '<li class="list-group-item text-center text-muted py-5" id="carrinho-vazio">Nenhum item adicionado ainda.</li>';
            document.getElementById('total-geral').innerText = 'R$ 0,00';
            return;
        }

        carrinho.forEach((item, index) => {
            total += item.preco * item.quantidade;
            lista.innerHTML += `
            <li class="list-group-item d-flex justify-content-between align-items-center p-3">
                <div>
                    <span class="badge bg-secondary me-2">${item.quantidade}x</span>
                    <strong>${item.nome}</strong>
                </div>
                <div class="d-flex align-items-center">
                    <span class="text-success fw-bold me-3">R$ ${(item.preco * item.quantidade).toFixed(2).replace('.', ',')}</span>
                    <button class="btn btn-sm btn-outline-danger" onclick="removerDoCarrinho(${index})">X</button>
                </div>
            </li>
        `;
        });

        document.getElementById('total-geral').innerText = 'R$ ' + total.toFixed(2).replace('.', ',');
    }

    function enviarPedido() {
        if (carrinho.length === 0) {
            alert('Adicione itens antes de enviar!');
            return;
        }

        // Muda o texto do botão para indicar processamento
        const btn = document.querySelector('button[onclick="enviarPedido()"]');
        const textoOriginal = btn.innerText;
        btn.innerText = 'Enviando...';
        btn.disabled = true;

        fetch(`${BASE_URL}/api/lancarItens`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                comanda_id: COMANDA_ID,
                itens: carrinho
            })
        })
            .then(response => response.json())
            .then(data => {
                if (data.success) {
                    alert('Pedido enviado para a produção!');
                    window.location.reload(); // Recarrega para limpar o carrinho (você verá o total atualizar na tela)
                } else {
                    alert('Erro: ' + data.erro);
                    btn.innerText = textoOriginal;
                    btn.disabled = false;
                }
            })
            .catch(error => {
                alert('Erro de comunicação com o servidor.');
                console.error(error);
                btn.innerText = textoOriginal;
                btn.disabled = false;
            });
    }

    function cancelarComanda() {
        let msg = "Tem certeza que deseja CANCELAR esta comanda?";
        if (carrinho.length > 0) {
            msg = "ATENÇÃO: Existem itens lançados nesta comanda. Se você cancelar, TODOS os itens serão cancelados e apagados da conta. Deseja continuar?";
        }

        if (confirm(msg)) {
            fetch(`${BASE_URL}/api/cancelarComanda/${COMANDA_ID}`, {
                method: 'POST',
                headers: { 'Accept': 'application/json' }
            })
                .then(res => res.json())
                .then(data => {
                    if (data.success) {
                        alert('Comanda cancelada. A mesa está livre.');
                        window.location.href = `${BASE_URL}/`;
                    } else {
                        alert('Erro: ' + data.erro);
                    }
                })
                .catch(err => {
                    alert('Erro de comunicação com o servidor.');
                });
        }
    }
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>