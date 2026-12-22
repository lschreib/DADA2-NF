process MERGE_PREDICTIONS {
    input:
        path(placement_tree_arc)
        path(placement_tree_bac)
        path(nsti_table_arc)
        path(nsti_table_bac)

    output:
        path("combined_marker_nsti_predicted.tsv.gz"), emit: merged_predictions

    script:
        """
        pick_best_domain.py \\
            -n2 archaea \\
            -n1 bacteria \\
            --tree_dom2 ${placement_tree_arc} \\
            --tree_dom1 ${placement_tree_bac} \\
            --tree_out_dom2 arc_reduced_placed_seqs.tre \\
            --tree_out_dom1 bac_reduced_placed_seqs.tre \\
            --nsti_table_dom2 ${nsti_table_arc} \\
            --nsti_table_dom1 ${nsti_table_bac} \\
            --nsti_table_out_dom2 arc_reduced_marker_nsti_predicted.tsv.gz \\
            --nsti_table_out_dom1 bac_reduced_marker_nsti_predicted.tsv.gz \\
            --nsti_table_out_combined combined_marker_nsti_predicted.tsv.gz
        """
}
