/*
Create a counts matrix for downstream analysis.
*/

// Enable typed processes
nextflow.enable.types = true

process COUNTS_MATRIX {
    label "process_high_memory"

    // Enable conda and install R packages if conda profile is set
    conda params.enable_conda ? "conda-forge::r-tidyr conda-forge::r-dplyr conda-forge::r-stringr conda-forge::r-optparse conda-forge::r-fs conda-forge::r-readr" : null

    // Use Singularity container or pull from Docker container for R packages (linux/amd64) if singularity profile is enabled
    container "${(workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container)
        ? 'oras://community.wave.seqera.io/library/r-data.table_r-dplyr_r-fs_r-optparse_pruned:31d82dc137b9269b'
        : 'community.wave.seqera.io/library/r-data.table_r-dplyr_r-fs_r-optparse_pruned:6270250c141a65eb'}"

    input:
    files: List<Path>
    columns_to_keep: Path
    nanobody: Boolean

    stage:
    stageAs files, "data/*"

    output:
    // counts_matrix: Path = file("counts_matrix.csv")
    file("counts_matrix.csv")

    script:
    if (nanobody) {
        """
        create_sequence_table_nano.r --input ./data --keep_cols ${columns_to_keep}
        """
    }
    else {
        """
        create_sequence_table_fab.r --input ./data --keep_cols ${columns_to_keep}
        """
    }

    stub:
    """
    touch counts_matrix.csv
    """
}
