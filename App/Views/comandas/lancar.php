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
                                                                                                                                                            <strong class="text-muted text-uppercase" style="font-size: 0.85rem;">
                                                                                                                                                                <?= $categoria_atual ?>
                                                                                                                                                            </strong>
                                                                                                                                                        </div>
                                                                                    <?php endif; ?>

                                                                    <!-- NOVO BLOCO DO PRODUTO -->
                                                            <div class="d-flex justify-content-between align-items-center p-2 border-bottom item-card add-to-cart-btn"
                                                                 data-id="<?= $prod['id'] ?>"
                                                                 data-nome="<?= htmlspecialchars($prod['nome'], ENT_QUOTES, 'UTF-8') ?>"
                                                                 data-preco="<?= (float) $prod['preco'] ?>"
                                                                 data-controla="<?= $prod['controla_estoque'] ? 'true' : 'false' ?>"
                                                                 data-estoque="<?= (float) $prod['estoque_atual'] ?>"
                                                                 data-peso="<?= $prod['vende_por_peso'] ? 'true' : 'false' ?>"
                                                                 data-variacoes=' <?= json_encode($prod['variacoes']) ?>'>

                    <!-- Imagem e Destaque -->
                    <div class="d-flex align-items-center flex-grow-1" style="cursor: pointer;">
                        <?php if ($prod['imagem_url']): ?>
                            <img src="<?= $prod['imagem_url'] ?>" alt="img"
                                style="width: 45px; height: 45px; object-fit: cover; border-radius: 8px; margin-right: 10px;">
                        <?php else: ?>
                            <div class="bg-secondary text-white d-flex align-items-center justify-content-center"
                                style="width: 45px; height: 45px; border-radius: 8px; margin-right: 10px;">
                                <i class="bi bi-image"></i>
                            </div>
                        <?php endif; ?>

                        <div>
                            <span class="fw-bold text-dark">
                                <?php if ($prod['destaque']): ?><i class="bi bi-star-fill text-warning"></i><?php endif; ?>
                                <?= $prod['nome'] ?>
                            </span>
                            <?php if ($prod['vende_por_peso']): ?>
                                <br><small class="text-primary fw-bold">Vendido por Kg</small>
                            <?php elseif ($prod['controla_estoque']): ?>
                                <br><small class="text-muted">Estoque: <?= (float) $prod['estoque_atual'] ?> un.</small>
                            <?php endif; ?>
                        </div>
                    </div>

                    <div class="d-flex align-items-center gap-3">
                        <div class="text-success fw-bold">
                            R$ <?= number_format($prod['preco'], 2, ',', '.') ?>
                        </div>
                        <button class="btn btn-sm btn-outline-danger"
                            onclick="event.stopPropagation(); esgotarProduto(<?= $prod['id'] ?>, '<?= addslashes($prod['nome']) ?>')">
                            <i class="bi bi-x-circle"></i>
                        </button>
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

<!-- Modal de Variações e Quantidade -->
<div class="modal fade" id="modalVariacao" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header bg-dark text-white">
                <h5 class="modal-title" id="modal-titulo-produto">Produto</h5>
                <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"
                    aria-label="Close"></button>
            </div>
            <div class="modal-body">
                <div class="mb-3">
                    <label class="form-label fw-bold">Escolha a Variação</label>
                    <select class="form-select form-select-lg" id="select-variacao">
                        <!-- Preenchido via JS -->
                    </select>
                </div>
                <div class="mb-3">
                    <label class="form-label fw-bold">Quantidade</label>
                    <input type="number" class="form-control form-control-lg" id="input-qtd-variacao" value="1" min="1"
                        step="1">
                </div>
            </div>
            <div class="modal-footer bg-light">
                <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancelar</button>
                <button type="button" class="btn btn-success fw-bold" onclick="confirmarVariacao()">Adicionar à
                    Comanda</button>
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
    let carrinho = <?= isset($itensExistentes) ? json_encode($itensExistentes) : '[]' ?>;
    const COMANDA_ID = <?= $comanda['id'] ?>;

    let produtoSelecionadoNoModal = null;

    document.addEventListener("DOMContentLoaded", function () {
        atualizarInterfaceCarrinho();

        document.querySelectorAll('.add-to-cart-btn').forEach(btn => {
            btn.addEventListener('click', function () {
                const id = parseInt(this.dataset.id);
                const nome = this.dataset.nome;
                const preco = parseFloat(this.dataset.preco);
                const controla = this.dataset.controla === 'true';
                const estoque = parseFloat(this.dataset.estoque);
                const vendePorPeso = this.dataset.peso === 'true';
                const variacoes = JSON.parse(this.dataset.variacoes);

                // 1. Se tem variações, abre o MODAL
                if (variacoes && variacoes.length > 0) {
                    produtoSelecionadoNoModal = { id, nome, controla, estoque };

                    // Preenche o título e o select do modal
                    document.getElementById('modal-titulo-produto').innerText = nome;
                    const select = document.getElementById('select-variacao');
                    select.innerHTML = '';

                    variacoes.forEach(v => {
                        select.innerHTML += `<option value="${v.id}" data-preco="${v.preco}">${v.nome} - R$ ${parseFloat(v.preco).toFixed(2).replace('.', ',')}</option>`;
                    });

                    document.getElementById('input-qtd-variacao').value = 1; // Reseta a quantidade

                    // Abre o modal do Bootstrap
                    const modal = new bootstrap.Modal(document.getElementById('modalVariacao'));
                    modal.show();
                    return;
                }

                // 2. Se vende por peso, pede o peso
                if (vendePorPeso) {
                    let qtdKg = prompt(`Quantos Kg de ${nome}? (Ex: 0,450)`);
                    if (qtdKg) {
                        let qtdLimpa = qtdKg.replace(',', '.');
                        if (!isNaN(qtdLimpa) && parseFloat(qtdLimpa) > 0) {
                            adicionarAoCarrinho(id, nome, preco, false, 9999, parseFloat(qtdLimpa));
                        } else {
                            alert('Por favor, digite um peso válido.');
                        }
                    }
                    return;
                }

                // 3. Produto normal (sem variação, sem peso)
                adicionarAoCarrinho(id, nome, preco, controla, estoque, 1);
            });
        });
    });

    // Função chamada quando o usuário clica em "Adicionar à Comanda" no Modal
    function confirmarVariacao() {
        if (!produtoSelecionadoNoModal) return;

        const select = document.getElementById('select-variacao');
        const opcaoSelecionada = select.options[select.selectedIndex];

        const variacaoId = parseInt(opcaoSelecionada.value); // Pega o ID da variação
        const variacaoNome = opcaoSelecionada.text.split(' - ')[0];
        const variacaoPreco = parseFloat(opcaoSelecionada.dataset.preco);
        const quantidade = parseFloat(document.getElementById('input-qtd-variacao').value) || 1;

        const p = produtoSelecionadoNoModal;

        // Envia o variacaoId como último parâmetro
        adicionarAoCarrinho(p.id, `${p.nome} (${variacaoNome})`, variacaoPreco, p.controla, p.estoque, quantidade, variacaoId);

        const modalElement = document.getElementById('modalVariacao');
        const modal = bootstrap.Modal.getInstance(modalElement);
        modal.hide();
    }

    // Atualizar a assinatura da função para aceitar quantidade personalizada
    function adicionarAoCarrinho(id, nome, preco, controlaEstoque, estoqueAtual, qtdParaAdicionar = 1, variacaoId = null) {
        // Compara o ID do produto E o ID da variação
        let item = carrinho.find(i => parseInt(i.id) === id && (i.variacao_id || null) === variacaoId);
        let qtdAtualNoCarrinho = item ? parseFloat(item.quantidade) : 0;

        if (controlaEstoque && (qtdAtualNoCarrinho + qtdParaAdicionar) > estoqueAtual) {
            alert(`Estoque insuficiente! Restam apenas ${estoqueAtual} unidades de ${nome}.`);
            return;
        }

        if (item) {
            item.quantidade = parseFloat(item.quantidade) + qtdParaAdicionar;
        } else {
            let qtdFinal = qtdParaAdicionar % 1 === 0 ? parseInt(qtdParaAdicionar) : parseFloat(qtdParaAdicionar).toFixed(3);
            carrinho.push({ id: id, variacao_id: variacaoId, nome: nome, preco: preco, quantidade: qtdFinal });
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
            // AQUI ESTAVA O ERRO: Usar parseFloat para aceitar decimais
            let qtd = parseFloat(item.quantidade);
            let subtotal = parseFloat(item.preco) * qtd;
            total += subtotal;

            // Formata a exibição: se for quebrado (ex: 0.755), mostra 0.755x. Se for inteiro (ex: 2.000), mostra 2x.
            let qtdExibicao = qtd % 1 === 0 ? qtd : qtd.toFixed(3);

            lista.innerHTML += `
                <li class="list-group-item d-flex justify-content-between align-items-center p-3">
                    <div>
                        <span class="badge bg-secondary me-2">${qtdExibicao}x</span>
                        <strong>${item.nome}</strong>
                    </div>
                    <div class="d-flex align-items-center">
                        <span class="text-success fw-bold me-3">R$ ${subtotal.toFixed(2).replace('.', ',')}</span>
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

        const btn = document.querySelector('button[onclick="enviarPedido()"]');
        const textoOriginal = btn.innerText;
        btn.innerText = 'Enviando...';
        btn.disabled = true;

        fetch(`${BASE_URL}/api/lancarItens`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ comanda_id: COMANDA_ID, itens: carrinho })
        })
            .then(response => response.json())
            .then(data => {
                if (data.success) {
                    alert('Pedido enviado para a produção!');
                    window.location.reload();
                } else {
                    alert('Erro: ' + data.erro);
                    btn.innerText = textoOriginal;
                    btn.disabled = false;
                }
            })
            .catch(error => {
                alert('Erro de comunicação com o servidor.');
                btn.innerText = textoOriginal;
                btn.disabled = false;
            });
    }

    function cancelarComanda() {
        let msg = "Tem certeza que deseja CANCELAR esta comanda?";
        if (carrinho.length > 0) {
            msg = "ATENÇÃO: Existem itens lançados nesta comanda. Se você cancelar, TODOS os itens serão cancelados e a mesa liberada. Deseja continuar?";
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
                .catch(err => alert('Erro de comunicação com o servidor.'));
        }
    }

    function esgotarProduto(id, nome) {
        if (confirm(`O "${nome}" acabou no estoque? Ele será removido do cardápio.`)) {
            fetch(`${BASE_URL}/api/esgotarProduto/${id}`, { method: 'POST' })
                .then(res => res.json())
                .then(data => {
                    if (data.success) window.location.reload();
                    else alert('Erro ao atualizar o produto.');
                })
                .catch(err => alert('Erro de comunicação.'));
        }
    }
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>