<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<!-- Topo: Informações da Mesa -->
<div class="card shadow-sm mb-4 border-0">
    <div class="card-body d-flex justify-content-between align-items-center bg-white rounded">
        <div>
            <h3 class="fw-bold mb-0 text-dark"><i class="bi bi-receipt-cutoff"></i> Mesa <?= $comanda['mesa_numero'] ?></h3>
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

            <?php if ($_SESSION['usuario_perfil'] != 'caixa'): ?>
                <button class="btn btn-outline-danger" onclick="cancelarComanda()">Cancelar</button>
            <?php endif; ?>

            <!-- Apenas Gerente e Caixa veem o botão de fechar conta -->
            <?php if (in_array($_SESSION['usuario_perfil'], ['admin', 'gerente', 'caixa'])): ?>
                <a href="<?= BASE_URL ?>/comandas/pagar/<?= $comanda['id'] ?>" class="btn btn-danger"
                    onclick="return verificarItensPendentes()">Fechar Conta</a>
            <?php endif; ?>
        </div>
    </div>
</div>

<?php if (isset($_GET['erro']) && $_GET['erro'] === 'pendentes'): ?>
    <div class="alert alert-danger alert-dismissible fade show shadow-sm">
        <i class="bi bi-x-octagon-fill"></i> <strong>Conta Bloqueada:</strong> Existem itens na cozinha/bar aguardando
        preparo.
        Cancele os itens no botão <strong>"X"</strong> do carrinho ou aguarde a cozinha marcar como pronto antes de fechar a
        conta.
        <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
    </div>
<?php endif; ?>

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
                            <div class="col-12 mt-3 mb-1">
                                <h6 class="text-uppercase text-muted fw-bold border-bottom pb-2" style="letter-spacing: 1px;">
                                    <?= $categoria_atual ?>
                                </h6>
                            </div>
                        <?php endif; ?>

                        <div class="col-12 col-sm-6 col-md-4">
                            <!-- ATENÇÃO AO FECHAMENTO DA TAG AQUI NO FINAL DO data-complementos -->
                            <div class="card h-100 shadow-sm border-0 item-card add-to-cart-btn"
                                style="cursor: pointer; transition: transform 0.1s; border-left: 4px solid #198754 !important;"
                                data-id="<?= $prod['id'] ?>"
                                data-nome="<?= htmlspecialchars($prod['nome'], ENT_QUOTES, 'UTF-8') ?>"
                                data-preco="<?= (float) $prod['preco'] ?>"
                                data-controla="<?= $prod['controla_estoque'] ? 'true' : 'false' ?>"
                                data-estoque="<?= (float) $prod['estoque_atual'] ?>"
                                data-peso="<?= $prod['vende_por_peso'] ? 'true' : 'false' ?>"
                                data-variacoes='<?= htmlspecialchars(json_encode($prod['variacoes']), ENT_QUOTES, 'UTF-8') ?>'
                                data-complementos='<?= htmlspecialchars(json_encode($prod['grupos_complementos']), ENT_QUOTES, 'UTF-8') ?>'>



                                <div class="card-body p-2 d-flex">
                                    <!-- Foto do Produto -->
                                    <div class="me-3">
                                        <?php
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
                                                    <?php if (isset($prod['promo_ativa_agora']) && $prod['promo_ativa_agora']): ?>
                                                        <?php if (!empty($prod['is_happy_hour'])): ?>
                                                            <span class="badge bg-danger ms-1" style="font-size:0.6rem;">HAPPY
                                                                HOUR</span>
                                                        <?php else: ?>
                                                            <span class="badge bg-warning text-dark ms-1"
                                                                style="font-size:0.6rem;">PROMOÇÃO</span>
                                                        <?php endif; ?>
                                                    <?php elseif (isset($prod['em_promocao']) && ($prod['em_promocao'] === 't' || $prod['em_promocao'] === true)): ?>
                                                        <span class="badge bg-secondary ms-1" style="font-size:0.6rem;">PROMO
                                                            (FORA DE HORÁRIO)</span>
                                                    <?php endif; ?>
                                                </h6>
                                                <button class="btn btn-sm text-danger p-0 ms-2" title="Marcar como esgotado"
                                                    onclick="event.stopPropagation(); esgotarProduto(<?= $prod['id'] ?>, '<?= addslashes($prod['nome']) ?>')">
                                                    <i class="bi bi-x-circle"></i>
                                                </button>
                                            </div>
                                            <?php if ($prod['vende_por_peso']): ?>
                                                <small class="text-primary fw-bold d-block" style="font-size: 0.75rem;">Vendido
                                                    por Kg</small>
                                            <?php elseif ($prod['controla_estoque']): ?>
                                                <small class="text-muted d-block" style="font-size: 0.75rem;">Estoque:
                                                    <?= (float) $prod['estoque_atual'] ?> un.</small>
                                            <?php else: ?>
                                                <small class="text-muted d-block" style="font-size: 0.75rem;">&nbsp;</small>
                                            <?php endif; ?>
                                        </div>
                                        <div class="text-success fw-bold fs-5 mt-1">
                                            R$ <?= number_format($prod['preco'], 2, ',', '.') ?>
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
                <label class="fw-bold text-success fs-5 mb-0"><i class="bi bi-tag-fill"></i> Cartão Nº</label>
                <div class="d-flex gap-2">
                    <input type="text" id="identificador-cartao"
                        class="form-control form-control-lg text-center fw-bold fs-2 shadow-sm"
                        style="width: 130px; border: 2px solid #198754; color: #198754;" value="1" inputmode="numeric"
                        autocomplete="off">
                    <button type="button" class="btn btn-warning fw-bold px-3" onclick="puxarCartao()">Puxar
                        Balança</button>
                </div>
            </div>
            <div class="card-body p-0" style="max-height: 55vh; overflow-y: auto;">
                <ul class="list-group list-group-flush" id="lista-carrinho">
                    <li class="list-group-item text-center text-muted py-5" id="carrinho-vazio">
                        Nenhum item adicionado ainda.
                    </li>
                </ul>
            </div>
            <div class="card-footer bg-white p-3">
                <?php if ($_SESSION['usuario_perfil'] != 'caixa'): ?>
                    <button class="btn btn-success w-100 fw-bold py-2" onclick="enviarPedido()">
                        Enviar para Cozinha/Bar
                    </button>
                <?php else: ?>
                    <button class="btn btn-secondary w-100 fw-bold py-2" disabled>
                        Modo Caixa (Apenas Leitura)
                    </button>
                <?php endif; ?>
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
                        <input type="number" class="form-control form-control-lg" id="input-qtd-variacao" value="1"
                            min="1" step="1">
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

    <!-- Modal de Complementos -->
    <div class="modal fade" id="modalComplementos" tabindex="-1" aria-hidden="true">
        <div class="modal-dialog modal-dialog-centered modal-dialog-scrollable">
            <div class="modal-content border-0 shadow">
                <div class="modal-header bg-dark text-white">
                    <h5 class="modal-title" id="modal-titulo-complemento">Adicionais</h5>
                    <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"
                        aria-label="Close"></button>
                </div>
                <div class="modal-body" id="modal-corpo-complementos">
                    <!-- Os grupos de complementos serão inseridos aqui via JS -->
                </div>
                <div class="modal-footer bg-light d-flex justify-content-between">
                    <div class="fw-bold fs-5">Total: <span id="total-complementos" class="text-success">R$ 0,00</span>
                    </div>
                    <button type="button" class="btn btn-success fw-bold" onclick="confirmarComplementos()">Adicionar ao
                        Carrinho</button>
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
        const TOTAL_BANCO = <?= (float) $comanda['total'] ?>;
        let produtoSelecionadoNoModal = null;
        let produtoComplementoAtual = null;

        document.addEventListener("DOMContentLoaded", function() {
            atualizarInterfaceCarrinho();

            document.querySelectorAll('.add-to-cart-btn').forEach(btn => {
                btn.addEventListener('click', function() {
                    const id = parseInt(this.dataset.id);
                    const nome = this.dataset.nome;
                    const preco = parseFloat(this.dataset.preco);
                    const controla = this.dataset.controla === 'true';
                    const estoque = parseFloat(this.dataset.estoque) || 0;
                    const vendePorPeso = this.dataset.peso === 'true';

                    let variacoes = [];
                    try {
                        variacoes = JSON.parse(this.dataset.variacoes || '[]') || [];
                    } catch (e) {
                        console.error("Erro variações", e);
                    }

                    let complementos = [];
                    try {
                        complementos = JSON.parse(this.dataset.complementos || '[]') || [];
                    } catch (e) {
                        console.error("Erro complementos", e);
                    }

                    // 1. Variações
                    if (Array.isArray(variacoes) && variacoes.length > 0) {
                        produtoSelecionadoNoModal = {
                            id,
                            nome,
                            controla,
                            estoque,
                            complementos
                        };
                        document.getElementById('modal-titulo-produto').innerText = nome;
                        const select = document.getElementById('select-variacao');
                        select.innerHTML = '';

                        variacoes.forEach(v => {
                            let controlaVar = (v.controla_estoque === true || v.controla_estoque === 't');
                            let estoqueVar = controlaVar ? (parseFloat(v.estoque_atual) || 0) : 0;

                            let extras = [];
                            if (controlaVar) extras.push(`Estoque: ${estoqueVar}`);
                            if (v.promo_ativa_agora) {
                                extras.push(v.is_happy_hour ? 'HAPPY HOUR' : 'PROMOÇÃO');
                            }
                            let textoExtras = extras.length ? ` (${extras.join(' | ')})` : '';

                            select.innerHTML += `<option value="${v.id}" data-preco="${v.preco}" data-controla="${controlaVar}" data-estoque="${estoqueVar}">${v.nome} - R$ ${parseFloat(v.preco).toFixed(2).replace('.', ',')}${textoExtras}</option>`;
                        });
                        document.getElementById('input-qtd-variacao').value = 1;
                        new bootstrap.Modal(document.getElementById('modalVariacao')).show();
                        return;
                    }

                    // 2. Vende por Peso
                    if (vendePorPeso) {
                        let qtdKg = prompt(`Quantos Kg de ${nome}? (Ex: 0,450)`);
                        if (qtdKg) {
                            let qtdLimpa = qtdKg.replace(',', '.');
                            if (!isNaN(qtdLimpa) && parseFloat(qtdLimpa) > 0) {
                                adicionarAoCarrinho(id, nome, preco, false, 9999, parseFloat(qtdLimpa), null, []);
                            } else {
                                alert('Por favor, digite um peso válido.');
                            }
                        }
                        return;
                    }

                    // 3. Complementos
                    if (Array.isArray(complementos) && complementos.length > 0) {
                        abrirModalComplementos(id, nome, preco, complementos, null);
                        return;
                    }

                    // 4. Produto Normal
                    adicionarAoCarrinho(id, nome, preco, controla, estoque, 1, null, []);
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

            if (controlaVar && quantidade > estoqueVar) {
                alert(`Estoque insuficiente! Restam apenas ${estoqueVar} unidades desta variação.`);
                return;
            }

            const p = produtoSelecionadoNoModal;
            bootstrap.Modal.getInstance(document.getElementById('modalVariacao')).hide();

            if (Array.isArray(p.complementos) && p.complementos.length > 0) {
                abrirModalComplementos(p.id, `${p.nome} (${variacaoNome})`, variacaoPreco, p.complementos, variacaoId);
            } else {
                adicionarAoCarrinho(p.id, `${p.nome} (${variacaoNome})`, variacaoPreco, controlaVar, estoqueVar, quantidade, variacaoId, []);
            }
        }

        function adicionarAoCarrinho(id, nome, preco, controlaEstoque, estoqueAtual, qtdParaAdicionar = 1, variacaoId = null, complementos = [], precoJaCalculado = false) {
            if (!Array.isArray(complementos)) complementos = [];
            const compIds = complementos.map(c => c.id).sort().join(',');
            const assinatura = `${id}_${variacaoId}_${compIds}`;

            let item = carrinho.find(i => i.assinatura === assinatura);

            let qtdAtual = item ? (parseFloat(item.qtd_enviada) + parseFloat(item.qtd_nova)) : 0;
            if (controlaEstoque && (qtdAtual + qtdParaAdicionar) > estoqueAtual) {
                alert(`Estoque insuficiente! Restam apenas ${estoqueAtual} unidades de ${nome}.`);
                return;
            }

            let precoTotalItem = preco;
            if (!precoJaCalculado) complementos.forEach(c => precoTotalItem += c.preco);

            if (item) {
                item.qtd_nova = parseFloat(item.qtd_nova) + qtdParaAdicionar;
            } else {
                carrinho.push({
                    assinatura: assinatura,
                    id: id,
                    variacao_id: variacaoId,
                    nome: nome,
                    preco: precoTotalItem,
                    preco_base: preco,
                    qtd_enviada: 0,
                    qtd_nova: qtdParaAdicionar,
                    complementos: complementos
                });
            }
            atualizarInterfaceCarrinho();
        }

        function atualizarInterfaceCarrinho() {
            const lista = document.getElementById('lista-carrinho');
            lista.innerHTML = '';
            let totalNovos = 0;

            if (carrinho.length === 0) {
                lista.innerHTML = '<li class="list-group-item text-center text-muted py-5">Nenhum item adicionado ainda.</li>';
                document.getElementById('total-geral').innerText = 'R$ ' + TOTAL_BANCO.toFixed(2).replace('.', ',');
                return;
            }

            carrinho.forEach((item, index) => {
                let qtdEnviada = item.qtd_enviada !== undefined ? parseFloat(item.qtd_enviada) : (parseFloat(item.quantidade) || 0);
                let qtdNova = item.qtd_nova !== undefined ? parseFloat(item.qtd_nova) : (item.enviado === false ? parseFloat(item.quantidade) : 0);
                let qtdTotal = qtdEnviada + qtdNova;

                if (qtdTotal === 0) return; // Se cancelou tudo, não mostra

                let subtotal = (parseFloat(item.preco) || 0) * qtdTotal;

                if (qtdNova > 0) {
                    totalNovos += (parseFloat(item.preco) || 0) * qtdNova;
                }

                let qtdExibicao = qtdTotal % 1 === 0 ? qtdTotal : qtdTotal.toFixed(3);
                let textoComplementos = '';
                if (item.complementos && item.complementos.length > 0) {
                    let nomes = item.complementos.map(c => c.nome).join(', ');
                    textoComplementos = `<br><small class="text-muted" style="font-size: 0.75rem;"><i class="bi bi-plus-circle"></i> ${nomes}</small>`;
                }

                let statusIcon = qtdEnviada > 0 ? '<i class="bi bi-check-circle-fill text-success ms-2" title="Já enviado"></i>' : '';

                lista.innerHTML += `
                <li class="list-group-item d-flex justify-content-between align-items-center p-3">
                    <div style="max-width: 70%;">
                        <span class="badge bg-secondary me-2">${qtdExibicao}x</span>
                        <strong>${item.nome}</strong> ${statusIcon}
                        ${textoComplementos}
                    </div>
                    <div class="d-flex align-items-center">
                        <span class="text-success fw-bold me-3">R$ ${subtotal.toFixed(2).replace('.', ',')}</span>
                        <button class="btn btn-sm btn-outline-danger" onclick="removerDoCarrinho(${index})">X</button>
                    </div>
                </li>
            `;
            });

            let totalGeral = TOTAL_BANCO + totalNovos;
            document.getElementById('total-geral').innerText = 'R$ ' + totalGeral.toFixed(2).replace('.', ',');
        }

        function removerDoCarrinho(index) {
            let item = carrinho[index];
            let qtdEnviada = item.qtd_enviada !== undefined ? parseFloat(item.qtd_enviada) : 0;

            if (qtdEnviada > 0) {
                if (confirm("Este item já foi enviado. Deseja CANCELAR a produção dele?")) {
                    document.body.style.cursor = 'wait';
                    fetch(`${BASE_URL}/api/cancelarItensEnviados`, {
                        method: 'POST',
                        headers: {
                            'Content-Type': 'application/json'
                        },
                        body: JSON.stringify({
                            item_ids: item.item_ids
                        })
                    }).then(res => res.json()).then(data => {
                        document.body.style.cursor = 'default';
                        if (data.success) window.location.reload();
                        else alert('Erro: ' + data.erro);
                    }).catch(err => {
                        document.body.style.cursor = 'default';
                        alert('Erro de comunicação.');
                    });
                }
            } else {
                carrinho.splice(index, 1);
                atualizarInterfaceCarrinho();
            }
        }

        function enviarPedido() {
            const itensNovos = carrinho.filter(i => {
                let qtdNova = i.qtd_nova !== undefined ? parseFloat(i.qtd_nova) : (i.enviado === false ? parseFloat(i.quantidade) : 0);
                return qtdNova > 0;
            }).map(i => {
                let qtdNova = i.qtd_nova !== undefined ? parseFloat(i.qtd_nova) : parseFloat(i.quantidade);
                return {
                    id: i.id,
                    variacao_id: i.variacao_id,
                    nome: i.nome,
                    preco: i.preco,
                    quantidade: qtdNova,
                    complementos: i.complementos
                };
            });

            if (itensNovos.length === 0) {
                alert('Todos os itens já foram enviados para a cozinha!');
                return;
            }

            const btn = document.querySelector('button[onclick="enviarPedido()"]');
            const textoOriginal = btn.innerText;
            btn.innerText = 'Enviando...';
            btn.disabled = true;
            const cartao = document.getElementById('identificador-cartao').value || '1';

            fetch(`${BASE_URL}/api/lancarItens`, {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify({
                        comanda_id: COMANDA_ID,
                        itens: itensNovos,
                        cartao: cartao
                    })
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
                msg = "ATENÇÃO: Existem itens lançados. Se cancelar, TODOS serão cancelados e a mesa liberada. Continuar?";
            }

            if (confirm(msg)) {
                fetch(`${BASE_URL}/api/cancelarComanda/${COMANDA_ID}`, {
                        method: 'POST',
                        headers: {
                            'Accept': 'application/json'
                        }
                    })
                    .then(res => res.json())
                    .then(data => {
                        if (data.success) {
                            alert('Comanda cancelada com sucesso.');
                            window.location.href = `${BASE_URL}/`;
                        } else {
                            alert('Erro: ' + data.erro);
                        }
                    })
                    .catch(err => alert('Erro de comunicação com o servidor.'));
            }
        }

        function esgotarProduto(id, nome) {
            if (confirm(`O "${nome}" acabou no estoque?`)) {
                fetch(`${BASE_URL}/api/esgotarProduto/${id}`, {
                        method: 'POST'
                    })
                    .then(res => res.json()).then(data => {
                        if (data.success) window.location.reload();
                        else alert('Erro.');
                    })
                    .catch(err => alert('Erro.'));
            }
        }

        function puxarCartao() {
            const cartao = document.getElementById('identificador-cartao').value || '1';
            if (confirm(`Buscar itens da balança para o Cartão ${cartao}?`)) {
                fetch(`${BASE_URL}/api/puxarItensCartao`, {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify({
                        cartao: cartao,
                        comanda_id: COMANDA_ID
                    })
                }).then(res => res.json()).then(data => {
                    if (data.success) {
                        if (data.msg) alert(data.msg);
                        window.location.reload();
                    } else {
                        alert('Erro: ' + data.erro);
                    }
                }).catch(err => alert('Erro de comunicação.'));
            }
        }

        function abrirModalComplementos(id, nome, preco, grupos, variacaoId) {
            produtoComplementoAtual = {
                id,
                nome,
                preco,
                grupos,
                variacaoId
            };
            document.getElementById('modal-titulo-complemento').innerText = "Adicionais: " + nome;
            const corpo = document.getElementById('modal-corpo-complementos');
            corpo.innerHTML = '';

            grupos.forEach(grupo => {
                let html = `<div class="mb-3 border-bottom pb-2"><strong>${grupo.nome}</strong> <small class="text-muted">(${grupo.min} a ${grupo.max} opções)</small><hr class="my-1">`;
                if (grupo.itens && grupo.itens.length > 0) {
                    grupo.itens.forEach(item => {
                        html += `
                    <div class="form-check">
                        <input class="form-check-input comp-checkbox" type="checkbox" 
                               value="${item.id}" data-nome="${item.nome}" data-preco="${item.preco}" 
                               data-regra="${grupo.regra || 'soma'}"
                               id="comp-${grupo.id}-${item.id}" data-grupo="${grupo.id}" data-max="${grupo.max}">
                        <label class="form-check-label w-100 d-flex justify-content-between" for="comp-${grupo.id}-${item.id}">
                            <span>${item.nome}</span><span class="text-success">+ R$ ${item.preco.toFixed(2).replace('.', ',')}</span>
                        </label>
                    </div>`;
                    });
                } else {
                    html += `<small class="text-muted">Nenhuma opção cadastrada.</small>`;
                }
                html += `</div>`;
                corpo.innerHTML += html;
            });

            document.querySelectorAll('.comp-checkbox').forEach(chk => {
                chk.addEventListener('change', function() {
                    const grupoId = this.dataset.grupo;
                    const max = parseInt(this.dataset.max);
                    const checkadosNoGrupo = document.querySelectorAll(`.comp-checkbox[data-grupo="${grupoId}"]:checked`);
                    if (checkadosNoGrupo.length > max) {
                        this.checked = false;
                        alert(`Você só pode escolher até ${max} opções neste grupo.`);
                    }
                    calcularTotalComplementos();
                });
            });

            calcularTotalComplementos();
            new bootstrap.Modal(document.getElementById('modalComplementos')).show();
        }

        function calcularTotalComplementos() {
            const grupos = {};
            document.querySelectorAll('.comp-checkbox:checked').forEach(chk => {
                const grupoId = chk.dataset.grupo;
                const regra = chk.dataset.regra;
                if (!grupos[grupoId]) grupos[grupoId] = {
                    regra: regra,
                    precos: []
                };
                grupos[grupoId].precos.push(parseFloat(chk.dataset.preco) || 0);
            });

            let totalAdicionais = 0;

            for (const id in grupos) {
                let precos = grupos[id].precos;
                let regra = grupos[id].regra;

                if (precos.length > 0) {
                    if (regra === 'maior_valor') {
                        totalAdicionais += Math.max(...precos);
                    } else if (regra === 'media') {
                        totalAdicionais += precos.reduce((a, b) => a + b, 0) / precos.length;
                    } else {
                        totalAdicionais += precos.reduce((a, b) => a + b, 0);
                    }
                }
            }

            const base = produtoComplementoAtual ? produtoComplementoAtual.preco : 0;
            document.getElementById('total-complementos').innerText = 'R$ ' + (base + totalAdicionais).toFixed(2).replace('.', ',');
        }

        function confirmarComplementos() {
            if (!produtoComplementoAtual) return;
            const p = produtoComplementoAtual;
            const selecionados = [];

            const grupos = {};
            document.querySelectorAll('.comp-checkbox:checked').forEach(chk => {
                const grupoId = chk.dataset.grupo;
                const regra = chk.dataset.regra;
                if (!grupos[grupoId]) grupos[grupoId] = {
                    regra: regra,
                    precos: []
                };
                grupos[grupoId].precos.push(parseFloat(chk.dataset.preco) || 0);

                selecionados.push({
                    id: parseInt(chk.value),
                    nome: chk.dataset.nome,
                    preco: parseFloat(chk.dataset.preco) || 0
                });
            });

            let totalAdicionais = 0;
            for (const id in grupos) {
                let precos = grupos[id].precos;
                let regra = grupos[id].regra;
                if (precos.length > 0) {
                    if (regra === 'maior_valor') totalAdicionais += Math.max(...precos);
                    else if (regra === 'media') totalAdicionais += precos.reduce((a, b) => a + b, 0) / precos.length;
                    else totalAdicionais += precos.reduce((a, b) => a + b, 0);
                }
            }

            const precoFinal = p.preco + totalAdicionais;

            adicionarAoCarrinho(p.id, p.nome, precoFinal, false, 0, 1, p.variacaoId, selecionados, true);

            bootstrap.Modal.getInstance(document.getElementById('modalComplementos')).hide();
        }
    </script>
    <?php require_once __DIR__ . '/../layouts/footer.php'; ?>