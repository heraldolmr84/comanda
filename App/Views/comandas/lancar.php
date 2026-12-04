<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<!-- Topo: Informações da Mesa -->
<div class="card shadow-sm mb-4 border-0">
    <div class="card-body d-flex justify-content-between align-items-center bg-white rounded">
        <div>
            <h3 class="fw-bold mb-0 text-dark">Mesa <?= $comanda['mesa_numero'] ?></h3>
            <span class="text-muted">Comanda #<?= $comanda['numero'] ?></span>
        </div>
        <div class="text-center">
            <h4 class="mb-0 text-success fw-bold" id="total-geral">R$
                <?= number_format($comanda['total'], 2, ',', '.') ?>
            </h4>
            <small class="text-muted">Total Atual</small>
        </div>
        <div>
            <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary">Voltar</a>
            <button class="btn btn-outline-danger" onclick="cancelarComanda()">Cancelar</button>
            <a href="<?= BASE_URL ?>/comandas/pagar/<?= $comanda['id'] ?>" class="btn btn-danger"
                onclick="return verificarItensPendentes()">Fechar Conta</a>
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
            <div class="card-body px-3 py-3" style="max-height: 65vh; overflow-y: auto;">
                <div class="row g-3 m-0">
                    <?php
                    $categoria_atual = '';
                    foreach ($cardapio as $prod):
                        if ($categoria_atual != $prod['categoria']):
                            $categoria_atual = $prod['categoria'];
                            ?>
                            <!-- Título da Categoria -->
                            <div class="col-12 mt-3 mb-1">
                                <h6 class="text-uppercase text-muted fw-bold border-bottom pb-2" style="letter-spacing: 1px;">
                                    <?= $categoria_atual ?>
                                </h6>
                            </div>
                        <?php endif; ?>

                        <!-- Cartão do Produto (Ocupa 1 coluna no celular, 2 no tablet/PC) -->
                        <div class="col-12 col-sm-6 col-md-4">
                            <div class="card h-100 shadow-sm border-0 item-card add-to-cart-btn"
                                style="cursor: pointer; transition: transform 0.1s; border-left: 4px solid #198754 !important;"
                                data-id="<?= $prod['id'] ?>"
                                data-nome="<?= htmlspecialchars($prod['nome'], ENT_QUOTES, 'UTF-8') ?>"
                                data-preco="<?= (float) $prod['preco'] ?>"
                                data-controla="<?= $prod['controla_estoque'] ? 'true' : 'false' ?>"
                                data-estoque="<?= (float) $prod['estoque_atual'] ?>"
                                data-peso="<?= $prod['vende_por_peso'] ? 'true' : 'false' ?>"
                                data-variacoes='<?= json_encode($prod['variacoes']) ?>'>

                                <div class="card-body p-2 d-flex">
                                    <!-- Foto do Produto -->
                                    <div class="me-3">
                                        <?php
                                        // Verifica se a imagem é uma URL externa (http) ou um arquivo local do upload
                                        $imagem = $prod['imagem_url'];
                                        if ($imagem && !str_starts_with($imagem, 'http')) {
                                            $imagem = BASE_URL . $imagem;
                                        }
                                        ?>

                                        <?php if ($imagem): ?>
                                            <img src="<?= $imagem ?>" alt="<?= $prod['nome'] ?>" class="rounded"
                                                style="width: 60px; height: 60px; object-fit: cover;">
                                        <?php else: ?>
                                            <div class="bg-light border text-muted d-flex align-items-center justify-content-center rounded"
                                                style="width: 60px; height: 60px;">
                                                <i class="bi bi-image fs-3"></i>
                                            </div>
                                        <?php endif; ?>
                                    </div>

                                    <!-- Informações do Produto -->
                                    <div class="flex-grow-1 d-flex flex-column justify-content-between">
                                        <div>
                                            <div class="d-flex justify-content-between align-items-start">
                                                <h6 class="fw-bold mb-1 text-dark" style="line-height: 1.2;">
                                                    <?php if ($prod['destaque']): ?>
                                                        <i class="bi bi-star-fill text-warning me-1"
                                                            style="font-size: 0.8rem;"></i>
                                                    <?php endif; ?>
                                                    <?= $prod['nome'] ?>
                                                </h6>

                                                <!-- Botão de Esgotar -->
                                                <button class="btn btn-sm text-danger p-0 ms-2" title="Marcar como esgotado"
                                                    onclick="event.stopPropagation(); esgotarProduto(<?= $prod['id'] ?>, '<?= addslashes($prod['nome']) ?>')">
                                                    <i class="bi bi-x-circle"></i>
                                                </button>
                                            </div>

                                            <!-- Pequena descrição / info de estoque -->
                                            <?php if ($prod['vende_por_peso']): ?>
                                                <small class="text-primary fw-bold d-block" style="font-size: 0.75rem;">Vendido
                                                    por Kg</small>
                                            <?php elseif ($prod['controla_estoque']): ?>
                                                <small class="text-muted d-block" style="font-size: 0.75rem;">Estoque:
                                                    <?= (float) $prod['estoque_atual'] ?> un.
                                                </small>
                                            <?php else: ?>
                                                <small class="text-muted d-block" style="font-size: 0.75rem;">&nbsp;</small>
                                            <?php endif; ?>
                                        </div>

                                        <!-- Preço em destaque -->
                                        <div class="text-success fw-bold fs-5 mt-1">
                                            R$
                                            <?= number_format($prod['preco'], 2, ',', '.') ?>
                                        </div>
                                    </div>
                                </div>
                            </div>
                        </div>
                    <?php endforeach; ?>
                </div>
            </div>
        </div>
    </div>

    <!-- Coluna Direita: Carrinho / Comanda -->
    <div class="col-md-5 mb-4">

        <div class="card shadow-sm border-0 h-100">
            <!-- Cabeçalho Verde do Carrinho -->
            <div class="card-header bg-success text-white fw-bold py-3">
                <span class="fs-5"><i class="bi bi-cart-check"></i> Itens Lançados</span>
            </div>

            <!-- Barra de Destaque do Cartão -->
            <div
                class="bg-success bg-opacity-10 p-3 border-bottom border-success d-flex justify-content-between align-items-center">
                <label for="identificador-cartao" class="fw-bold text-success fs-5 mb-0">
                    <i class="bi bi-tag-fill"></i> Cartão Nº
                </label>
                <input type="text" id="identificador-cartao"
                    class="form-control form-control-lg text-center fw-bold fs-2 shadow-sm"
                    style="width: 130px; border: 2px solid #198754; color: #198754;" value="1" inputmode="numeric"
                    autocomplete="off">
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

                // Tenta fazer o parse das variações, se der erro, assume array vazio
                let variacoes = [];
                try {
                    variacoes = JSON.parse(this.dataset.variacoes || '[]');
                } catch (e) { console.error('Erro no JSON de variações'); }

                // 1. Se tem variações, abre o MODAL
                if (variacoes && variacoes.length > 0) {
                    produtoSelecionadoNoModal = { id, nome, controla, estoque };

                    document.getElementById('modal-titulo-produto').innerText = nome;
                    const select = document.getElementById('select-variacao');
                    select.innerHTML = '';

                    variacoes.forEach(v => {
                        // Verifica de forma segura se a variação controla estoque
                        let controla = (v.controla_estoque === true || v.controla_estoque === 't');
                        let estoque = controla ? (parseFloat(v.estoque_atual) || 0) : 0;

                        let textoEstoque = controla ? ` (Estoque: ${estoque})` : '';

                        select.innerHTML += `<option value="${v.id}" data-preco="${v.preco}" data-controla="${controla}" data-estoque="${estoque}">${v.nome} - R$ ${parseFloat(v.preco).toFixed(2).replace('.', ',')}${textoEstoque}</option>`;
                    });

                    document.getElementById('input-qtd-variacao').value = 1;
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
                            adicionarAoCarrinho(id, nome, preco, false, 9999, parseFloat(qtdLimpa), null);
                        } else {
                            alert('Por favor, digite um peso válido.');
                        }
                    }
                    return;
                }

                // 3. Produto normal (sem variação, sem peso)
                adicionarAoCarrinho(id, nome, preco, controla, estoque, 1, null);
            });
        });
    });

    function confirmarVariacao() {
        if (!produtoSelecionadoNoModal) return;

        const select = document.getElementById('select-variacao');
        const opcaoSelecionada = select.options[select.selectedIndex];

        const variacaoId = parseInt(opcaoSelecionada.value);
        const variacaoNome = opcaoSelecionada.text.split(' - ')[0];
        const variacaoPreco = parseFloat(opcaoSelecionada.dataset.preco);
        const controlaVar = opcaoSelecionada.dataset.controla === 'true';
        const estoqueVar = parseFloat(opcaoSelecionada.dataset.estoque) || 0;
        const quantidade = parseFloat(document.getElementById('input-qtd-variacao').value) || 1;

        // Valida o estoque da variação
        if (controlaVar && quantidade > estoqueVar) {
            alert(`Estoque insuficiente! Restam apenas ${estoqueVar} unidades desta variação.`);
            return;
        }

        const p = produtoSelecionadoNoModal;
        // A correção é passar o 'controlaVar' e 'estoqueVar' (da variação) em vez do 'p.controla' e 'p.estoque' (do produto pai)
        adicionarAoCarrinho(p.id, `${p.nome} (${variacaoNome})`, variacaoPreco, controlaVar, estoqueVar, quantidade, variacaoId);

        const modalElement = document.getElementById('modalVariacao');
        const modal = bootstrap.Modal.getInstance(modalElement);
        modal.hide();
    }

    function adicionarAoCarrinho(id, nome, preco, controlaEstoque, estoqueAtual, qtdParaAdicionar = 1, variacaoId = null) {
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
        let item = carrinho[index];

        // Verifica de forma segura se o item tem IDs de banco de dados
        let temIds = item.item_ids && item.item_ids !== '[]' && item.item_ids !== 'null' && item.item_ids !== null;

        if (temIds) {
            if (confirm("Este item já foi enviado para a cozinha/bar. Deseja realmente CANCELAR a produção dele?")) {
                document.body.style.cursor = 'wait';

                fetch(`${BASE_URL}/api/cancelarItensEnviados`, {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ item_ids: item.item_ids })
                })
                    .then(res => res.json())
                    .then(data => {
                        document.body.style.cursor = 'default';
                        if (data.success) {
                            // Recarrega a página para atualizar os valores e o banco corretamente
                            window.location.reload();
                        } else {
                            alert('Erro ao cancelar: ' + data.erro);
                        }
                    })
                    .catch(err => {
                        document.body.style.cursor = 'default';
                        alert('Erro de comunicação.');
                    });
            }
        } else {
            // Se não tem item_ids, é um item novo que ainda não foi enviado, só remove da tela
            carrinho.splice(index, 1);
            atualizarInterfaceCarrinho();
        }
    }

    function verificarItensPendentes() {
        let temPendente = false;
        carrinho.forEach(item => {
            if (item.tem_pendente) temPendente = true;
        });

        if (temPendente) {
            return confirm("ATENÇÃO: Existem itens em preparo na cozinha/bar. Eles não podem ser cancelados após o fechamento. Deseja realmente fechar a conta agora?");
        }
        return true;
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
            let qtd = parseFloat(item.quantidade);
            let subtotal = parseFloat(item.preco) * qtd;
            total += subtotal;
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

        const cartao = document.getElementById('identificador-cartao').value || '1';

        fetch(`${BASE_URL}/api/lancarItens`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ comanda_id: COMANDA_ID, itens: carrinho, cartao: cartao })
        })
            .then(response => response.json())
            .then(data => {
                if (data.success) {
                    alert('Pedido enviado!');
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
            msg = "ATENÇÃO: Existem itens lançados. Se cancelar, TODOS serão cancelados. Continuar?";
        }

        if (confirm(msg)) {
            fetch(`${BASE_URL}/api/cancelarComanda/${COMANDA_ID}`, { method: 'POST' })
                .then(res => res.json())
                .then(data => {
                    if (data.success) {
                        alert('Comanda cancelada.');
                        window.location.href = `${BASE_URL}/`;
                    } else {
                        alert('Erro: ' + data.erro);
                    }
                })
                .catch(err => alert('Erro de comunicação.'));
        }
    }

    function esgotarProduto(id, nome) {
        if (confirm(`O "${nome}" acabou no estoque?`)) {
            fetch(`${BASE_URL}/api/esgotarProduto/${id}`, { method: 'POST' })
                .then(res => res.json())
                .then(data => {
                    if (data.success) window.location.reload();
                    else alert('Erro ao atualizar.');
                })
                .catch(err => alert('Erro de comunicação.'));
        }
    }
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>