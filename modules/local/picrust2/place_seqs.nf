process PLACE_SEQS {
    input:
        val(domain)
        path(feature_seqs)

    output:
        path("${domain}_placed_seqs.tre"), emit: placement

    script:
        """
        place_seqs.py \\
            -s ${feature_seqs} \\
            -o ${domain}_placed_seqs.tre \\
            -p ${task.cpus} \\
            -r ${domain} \\
            --intermediate placement_working_${domain}
        """
}
