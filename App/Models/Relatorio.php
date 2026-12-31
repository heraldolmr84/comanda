<?php
namespace App\Models;

use Core\Database;

class Relatorio {
    private $db;

    public function __construct() {
        $this->db = Database::getInstance();
    }

    public function obterKpis($inicio, $fim) {
        $stmt = $this->db->prepare("
            SELECT 
                COUNT(id) AS qtd_comandas,
                COALESCE(SUM(subtotal), 0) AS total_subtotal,
                COALESCE(SUM(desconto), 0) AS total_desconto,
                COALESCE(SUM(taxa_servico), 0) AS total_taxa,
                COALESCE(SUM(couvert_artistico), 0) AS total_cover,
                COALESCE(SUM(total), 0) AS total_geral
            FROM comandas
            WHERE estabelecimento_id = 1
              AND status = 'fechada'
              AND fechada_em >= :inicio
              AND fechada_em <= :fim
        ");
        $stmt->execute(['inicio' => $inicio, 'fim' => $fim]);
        $res = $stmt->fetch();
        $res['ticket_medio'] = ($res['qtd_comandas'] > 0) 
            ? ((float)$res['total_geral'] / (int)$res['qtd_comandas']) 
            : 0;
        return $res;
    }

    public function faturamentoPorForma($inicio, $fim) {
        $stmt = $this->db->prepare("
            SELECT p.forma_pagamento, COALESCE(SUM(p.valor), 0) AS total
            FROM pagamentos p
            JOIN comandas c ON c.id = p.comanda_id
            WHERE p.status = 'confirmado'
              AND c.status = 'fechada'
              AND c.fechada_em >= :inicio
              AND c.fechada_em <= :fim
            GROUP BY p.forma_pagamento
            ORDER BY total DESC
        ");
        $stmt->execute(['inicio' => $inicio, 'fim' => $fim]);
        return $stmt->fetchAll();
    }

    public function produtosMaisVendidos($inicio, $fim, $limite = 15) {
        $stmt = $this->db->prepare("
            SELECT 
                ci.nome_snapshot AS produto,
                SUM(ci.quantidade) AS quantidade_total,
                SUM(ci.total) AS faturamento_total
            FROM comanda_itens ci
            JOIN comandas c ON c.id = ci.comanda_id
            WHERE c.status = 'fechada'
              AND ci.status != 'cancelado'
              AND c.fechada_em >= :inicio
              AND c.fechada_em <= :fim
            GROUP BY ci.nome_snapshot
            ORDER BY quantidade_total DESC
            LIMIT :limite
        ");
        $stmt->bindValue(':inicio', $inicio);
        $stmt->bindValue(':fim', $fim);
        $stmt->bindValue(':limite', (int)$limite, \PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function faturamentoPorSetor($inicio, $fim) {
        $stmt = $this->db->prepare("
            SELECT 
                COALESCE(p.setor_producao, 'cozinha') AS setor,
                SUM(ci.total) AS total
            FROM comanda_itens ci
            JOIN comandas c ON c.id = ci.comanda_id
            JOIN produtos p ON p.id = ci.produto_id
            WHERE c.status = 'fechada'
              AND ci.status != 'cancelado'
              AND c.fechada_em >= :inicio
              AND c.fechada_em <= :fim
            GROUP BY p.setor_producao
        ");
        $stmt->execute(['inicio' => $inicio, 'fim' => $fim]);
        return $stmt->fetchAll();
    }

    public function panoramaAbertoAgora() {
        $stmt = $this->db->query("
            SELECT 
                COUNT(*) AS qtd_mesas_abertas,
                COALESCE(SUM(total), 0) AS valor_em_aberto
            FROM comandas
            WHERE status IN ('aberta', 'aguardando_pagamento')
              AND mesa_id IS NOT NULL
        ");
        return $stmt->fetch();
    }

    public function evolucaoUltimos7Dias() {
        $stmt = $this->db->query("
            SELECT 
                fechada_em::date AS dia,
                COUNT(*) AS qtd_comandas,
                COALESCE(SUM(total), 0) AS total_dia
            FROM comandas
            WHERE status = 'fechada'
              AND fechada_em >= CURRENT_DATE - INTERVAL '6 days'
            GROUP BY fechada_em::date
            ORDER BY dia ASC
        ");
        return $stmt->fetchAll();
    }
}