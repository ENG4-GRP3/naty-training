import { component$ } from "@builder.io/qwik";
import styles from "./page-loading.module.css";
import { withBase } from "../../utils/base-path";

interface PageLoadingProps {
    message?: string;
}

export const PageLoading = component$<PageLoadingProps>(({ message = "Carregando..." }) => {
    return (
        <div class={styles.overlay}>
            <div class={styles.card}>
                <div class={styles.card2}>
                    <div class={styles.logoWrapper}>
                        <img src={withBase("/images/naty-logo-transparent.png")} alt="NatyTraining" width={120} />
                    </div>

                    <div class={styles.barTrack}>
                        <div class={styles.barFill} />
                    </div>
                </div>

                {/*<p class={styles.message}>{message}</p>*/}
            </div>
        </div>
    );
});