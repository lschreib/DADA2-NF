process PREDICT_HIDDEN_STATE {
    input:
        val(domain)
        path(placement_tree)

    output:
        path("${domain}_marker_nsti_predicted.tsv"), emit: nsti_predicted

    script:
        """
        hsp.py \\
            -i 16S \\
            -r ${domain} \\
            -t ${placement_tree} \\
            -o ${domain}_marker_nsti_predicted.tsv \\
            -p ${task.cpus} \\
            -n
        """
}
