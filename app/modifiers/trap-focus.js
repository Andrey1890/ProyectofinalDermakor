import { modifier } from 'ember-modifier';

const FOCUSABLE_SELECTOR =
  'a[href], button:not([disabled]), textarea:not([disabled]), input:not([disabled]), select:not([disabled]), [tabindex]:not([tabindex="-1"])';

export default modifier(function trapFocus(
  element,
  _positional,
  { onClose } = {}
) {
  const previouslyFocused = document.activeElement;
  const prevOverflow = document.body.style.overflow;
  document.body.style.overflow = 'hidden';

  const getFocusable = () =>
    Array.from(element.querySelectorAll(FOCUSABLE_SELECTOR)).filter(
      (el) => el.offsetParent !== null
    );

  const rafId = window.requestAnimationFrame(() => {
    const focusables = getFocusable();
    if (focusables.length > 0) {
      focusables[0].focus();
    } else {
      element.setAttribute('tabindex', '-1');
      element.focus();
    }
  });

  function handleKeydown(event) {
    if (event.key === 'Escape') {
      event.preventDefault();
      if (typeof onClose === 'function') {
        onClose();
      }
      return;
    }
    if (event.key !== 'Tab') return;
    const focusables = getFocusable();
    if (focusables.length === 0) return;
    const first = focusables[0];
    const last = focusables[focusables.length - 1];
    if (event.shiftKey) {
      if (
        document.activeElement === first ||
        !element.contains(document.activeElement)
      ) {
        event.preventDefault();
        last.focus();
      }
    } else if (
      document.activeElement === last ||
      !element.contains(document.activeElement)
    ) {
      event.preventDefault();
      first.focus();
    }
  }

  function handleOverlayClick(event) {
    if (event.target === element && typeof onClose === 'function') {
      onClose();
    }
  }

  document.addEventListener('keydown', handleKeydown);
  element.addEventListener('click', handleOverlayClick);

  return () => {
    window.cancelAnimationFrame(rafId);
    document.removeEventListener('keydown', handleKeydown);
    element.removeEventListener('click', handleOverlayClick);
    document.body.style.overflow = prevOverflow;
    if (previouslyFocused && typeof previouslyFocused.focus === 'function') {
      previouslyFocused.focus();
    }
  };
});
