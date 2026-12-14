import { describe, it, expect, vi } from 'vitest'
import { mount, flushPromises } from '@vue/test-utils'
import CreateJobView from './CreateJobView.vue'

function mountView(create) {
  const pb = { collection: vi.fn(() => ({ create })) }
  const wrapper = mount(CreateJobView, {
    global: {
      config: { globalProperties: { pocketbase: pb } },
      stubs: {
        'router-link': { template: '<a><slot /></a>' },
        'b-card': { template: '<div><slot /></div>' },
        'b-row': { template: '<div><slot /></div>' },
        'b-col': { template: '<div><slot /></div>' },
        'b-form': { template: '<form @submit.prevent="$emit(\'submit\', $event)"><slot /></form>' },
        'b-form-group': { template: '<div><slot /></div>' },
        'b-form-input': { template: '<input />' },
        'b-form-checkbox': { template: '<input type="checkbox" />' },
        'b-button': {
          props: ['disabled', 'type'],
          template:
            '<button :type="type" :disabled="disabled" @click="$emit(\'click\')"><slot /></button>'
        },
        'b-alert': { template: '<div class="b-alert"><slot /></div>' },
        TipTapEditor: { template: '<div class="tiptap-stub"></div>' }
      }
    }
  })
  wrapper.vm.formData.description = '<p>Build things</p>'
  wrapper.vm.formData.how_to_apply = '<p>Email us</p>'
  return wrapper
}

const submitButton = (wrapper) => wrapper.find('button[type="submit"]')

describe('CreateJobView submit', () => {
  it('ignores repeat submits while a create is in flight', async () => {
    let resolveCreate
    const create = vi.fn(() => new Promise((resolve) => (resolveCreate = resolve)))
    const wrapper = mountView(create)

    await wrapper.find('form').trigger('submit')
    await wrapper.find('form').trigger('submit')
    await wrapper.find('form').trigger('submit')

    expect(create).toHaveBeenCalledTimes(1)
    expect(submitButton(wrapper).attributes('disabled')).toBeDefined()
    expect(submitButton(wrapper).text()).toBe('Submitting…')

    resolveCreate({})
    await flushPromises()

    expect(submitButton(wrapper).attributes('disabled')).toBeUndefined()
    expect(submitButton(wrapper).text()).toBe('Submit')
  })

  it('re-enables the button after a failed submit so the user can retry', async () => {
    const create = vi.fn().mockRejectedValueOnce(new Error('boom')).mockResolvedValueOnce({})
    const wrapper = mountView(create)

    await wrapper.find('form').trigger('submit')
    await flushPromises()

    expect(wrapper.find('.b-alert').text()).toContain('boom')
    expect(submitButton(wrapper).attributes('disabled')).toBeUndefined()

    wrapper.vm.formData.description = '<p>Build things</p>'
    wrapper.vm.formData.how_to_apply = '<p>Email us</p>'
    await wrapper.find('form').trigger('submit')
    await flushPromises()

    expect(create).toHaveBeenCalledTimes(2)
  })
})
