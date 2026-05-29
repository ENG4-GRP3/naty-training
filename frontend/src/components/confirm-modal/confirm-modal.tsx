import { component$, type PropFunction } from '@builder.io/qwik';
import styles from './confirm-modal.module.css';

interface ConfirmModalProps {
  isOpen: boolean;
  title: string;
  message: string;
  confirmLabel?: string;
  onConfirm$: PropFunction<() => void>;
  onCancel$: PropFunction<() => void>;
}

export const ConfirmModal = component$<ConfirmModalProps>((props) => {
  return (
    <div class={styles.overlay} style={{ display: props.isOpen ? 'flex' : 'none' }}>
      <div class={styles.modal}>
        <h2 class={styles.title}>{props.title}</h2>
        <p class={styles.message}>{props.message}</p>
        <div class={styles.actions}>
          <button class={styles.btnCancel} onClick$={props.onCancel$}>
            Cancelar
          </button>
          <button class={styles.btnConfirm} onClick$={props.onConfirm$}>
            {props.confirmLabel ?? "Confirmar"}
          </button>
        </div>
      </div>
    </div>
  );
});