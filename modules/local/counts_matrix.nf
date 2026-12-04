/*
Create a counts matrix for downstream analysis.
*/

// Enable typed processes
nextflow.enable.types = true

process COUNTS_MATRIX {
    label "process_high_memory"

    // Enable conda and install R packages if conda profile is set
    conda params.enable_conda ? "conda-forge::r-dplyr conda-forge::r-optparse conda-forge::r-readr conda-forge::r-data.table" : null

    // Use Singularity container or pull from Docker container for R packages (linux/amd64) if singularity profile is enabled
    container "${(workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container)
        ? 'oras://community.wave.seqera.io/library/r-data.table_r-dplyr_r-optparse_r-readr:42f9a38d9fc71de2'
        : 'community.wave.seqera.io/library/r-data.table_r-dplyr_r-optparse_r-readr:69d6a6bfb0244235'}"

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
    // if (nanobody) {
    //     """
    //     create_sequence_table_nano.r --input ./data --keep_cols ${columns_to_keep} --nanobdy
    //     """
    // }
    // else {
        """
        create_counts_matrix.r --input ./data --keep_cols ${columns_to_keep} --nanobody ${nanobody}
        """
    // }

    stub:
    """
    touch counts_matrix.csv
    """
}
