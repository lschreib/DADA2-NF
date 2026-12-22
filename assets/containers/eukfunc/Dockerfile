FROM rocker/r-ver:4.5.1
RUN echo 'options(repos = c(CRAN = "https://cloud.r-project.org"))' >>"${R_HOME}/etc/Rprofile.site"

LABEL org.opencontainers.image.vendor="National Research Council Canada" \
      org.opencontainers.image.authors="Lars Schreiber <lars.schreiber@nrc-cnrc.gc.ca>" \
      org.opencontainers.image.title="EukFunc" \
      org.opencontainers.image.version="v1.1.0"

#Install necessary system packages (all the lib* things are necessary to extend the image with additional R packages)      
RUN apt-get update > /dev/null && \
    apt-get install --no-install-recommends --yes \
        tini \
        git \
        > /dev/null && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

#Install necessary R packages
RUN set -e && \
    install2.r optparse R.utils readr data.table dplyr tidyr remotes
    
RUN set -e && \
    Rscript -e 'remotes::install_github("lentendu/EukFunc")' && \
    rm -rf /tmp/downloaded_packages

#Copy linkage script into container
COPY eukfunc_scripts /eukfunc_scripts

ENTRYPOINT ["tini", "--"]
CMD [ "/bin/bash" ]