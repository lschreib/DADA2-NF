process EUKFUNC_INTERPRET {
    input:
        path(feature_table)

    output:
        path("eukfunc"), emit: eukfunc_output

    script:
        """
        # Run EukFunc interpretation on the feature table
        Rscript /eukfunc_scripts/eukfunc.R \\
            -i ${feature_table} \\
            -o eukfunc_assign.txt
        mkdir -p eukfunc
        mv eukfunc_assign.txt eukfunc/eukfunc_assign.txt
        """
}
